import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../../medicine/domain/models/medicine.dart';
import '../domain/medicine_reminder_planner.dart';

/// Schedules and reconciles local alerts using the app's existing plugin.
class MedicineReminderNotificationService {
  MedicineReminderNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    MedicineReminderPlanner planner = const MedicineReminderPlanner(),
    this.pluginAlreadyInitialized = false,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _planner = planner;

  static const String _payloadPrefix = 'okhati-reminder-v1|';
  static const MethodChannel _timezoneChannel =
      MethodChannel('okhati/device_time_zone');
  static const AndroidNotificationChannel _soundChannel =
      AndroidNotificationChannel(
    'okhati_medicine_alarm_sound',
    'Medicine reminders',
    description: 'Loud scheduled medicine alarms.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );
  static const AndroidNotificationChannel _silentChannel =
      AndroidNotificationChannel(
    'okhati_medicine_alarm_silent',
    'Medicine reminders (silent)',
    description: 'Silent scheduled medicine alarms.',
    importance: Importance.max,
    playSound: false,
    enableVibration: true,
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final MedicineReminderPlanner _planner;
  final bool pluginAlreadyInitialized;
  bool _initialized = false;
  Future<void>? _initialization;

  Future<void> initialize() async {
    if (_initialized) return;
    final Future<void>? running = _initialization;
    if (running != null) return running;
    final Future<void> next = _initialize();
    _initialization = next;
    try {
      await next;
    } on Object {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    timezone_data.initializeTimeZones();
    await _setDeviceTimezone();

    if (!pluginAlreadyInitialized) {
      final bool? initialized = await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      if (initialized == false) {
        throw StateError(
          'Medicine reminder notifications could not initialize.',
        );
      }
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_soundChannel);
    await android?.createNotificationChannel(_silentChannel);
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    final bool notifications =
        await android.requestNotificationsPermission() ?? true;
    final bool exactAlarms =
        await android.requestExactAlarmsPermission() ?? true;
    return notifications && exactAlarms;
  }

  Future<void> synchronize({
    required String? userId,
    required Iterable<Medicine> medicines,
    required DateTime now,
    required String notificationTitle,
    required bool alarmSoundEnabled,
  }) async {
    await initialize();
    final List<MedicineReminderPlan> plans = userId == null
        ? const <MedicineReminderPlan>[]
        : _planner.plan(userId: userId, medicines: medicines, now: now);
    final Map<int, MedicineReminderPlan> desired = <int, MedicineReminderPlan>{
      for (final MedicineReminderPlan plan in plans) plan.id: plan,
    };
    final List<PendingNotificationRequest> pending =
        await _plugin.pendingNotificationRequests();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final bool canScheduleExact =
        await android?.canScheduleExactNotifications() ?? true;

    for (final PendingNotificationRequest request in pending) {
      if (!_isOwnedReminder(request.payload)) continue;
      final MedicineReminderPlan? next = desired[request.id];
      if (next == null || next.payload != request.payload) {
        await _plugin.cancel(request.id);
      }
    }

    for (final MedicineReminderPlan plan in plans) {
      await _plugin.zonedSchedule(
        plan.id,
        notificationTitle,
        _notificationBody(plan.medicine),
        _scheduledTime(plan.scheduledAt),
        NotificationDetails(
          android: AndroidNotificationDetails(
            alarmSoundEnabled
                ? 'okhati_medicine_alarm_sound'
                : 'okhati_medicine_alarm_silent',
            'Medicine reminders',
            channelDescription: alarmSoundEnabled
                ? 'Loud scheduled medicine alarms.'
                : 'Silent scheduled medicine alarms.',
            importance: Importance.max,
            priority: Priority.max,
            playSound: alarmSoundEnabled,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            category: AndroidNotificationCategory.alarm,
          ),
        ),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: canScheduleExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: plan.payload,
        matchDateTimeComponents:
            plan.repeatsWeekly ? DateTimeComponents.dayOfWeekAndTime : null,
      );
    }
  }

  Future<void> _setDeviceTimezone() async {
    String? zoneName;
    try {
      zoneName =
          await _timezoneChannel.invokeMethod<String>('getLocalTimeZone');
    } on PlatformException {
      zoneName = null;
    } on MissingPluginException {
      zoneName = null;
    }

    if (zoneName != null) {
      try {
        timezone.setLocalLocation(timezone.getLocation(zoneName));
        return;
      } on Exception {
        // A custom device zone may not exist in the bundled timezone database.
      }
    }

    final DateTime now = DateTime.now();
    final timezone.Location fixedOffset = timezone.Location(
      'device-fixed-offset',
      <int>[DateTime.utc(1).millisecondsSinceEpoch],
      const <int>[0],
      <timezone.TimeZone>[
        timezone.TimeZone(
          now.timeZoneOffset.inMilliseconds,
          isDst: false,
          abbreviation: now.timeZoneName,
        ),
      ],
    );
    timezone.setLocalLocation(fixedOffset);
  }

  timezone.TZDateTime _scheduledTime(DateTime value) => timezone.TZDateTime(
        timezone.local,
        value.year,
        value.month,
        value.day,
        value.hour,
        value.minute,
      );

  String _notificationBody(Medicine medicine) {
    final String? instruction = medicine.doseInstruction?.trim();
    if (instruction != null && instruction.isNotEmpty) return instruction;
    return '${medicine.strength} · ${medicine.doseAmount} '
        '${medicine.form ?? 'dose'}';
  }

  bool _isOwnedReminder(String? payload) =>
      payload?.startsWith(_payloadPrefix) ?? false;
}
