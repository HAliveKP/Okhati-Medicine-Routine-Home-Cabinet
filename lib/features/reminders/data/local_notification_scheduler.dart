import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:firebase_auth/firebase_auth.dart';
import '../domain/repositories/notification_scheduler.dart';
import '../../../core/utils/clock.dart';
import '../domain/models/dose_log_request.dart';
import '../presentation/reminder_action_handler.dart';

typedef NotificationActionLabels = Future<(String taken, String skip)>
    Function();

class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler(
    this.plugin,
    this.clock, {
    this.actionLabels,
  });
  final FlutterLocalNotificationsPlugin plugin;
  final Clock clock;
  final NotificationActionLabels? actionLabels;
  final Map<String, Set<int>> _ids = {};
  static int _stableId(String medicine, DateTime at) {
    final value =
        '${medicine}_${at.year}_${at.month}_${at.day}_${at.hour}_${at.minute}';
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> rescheduleAll(List<MedicineSchedule> schedules) async {
    await cancelAll();
    for (final schedule in schedules) {
      await replaceSchedule(
        medicineId: schedule.id,
        title: schedule.title,
        body: schedule.body,
        dates: schedule.dates,
        doseAmount: schedule.doseAmount,
        profileId: schedule.profileId,
      );
    }
  }

  @override
  Future<bool> requestPermissions() async {
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final notifications =
        await android?.requestNotificationsPermission() ?? true;
    final exact = await android?.requestExactAlarmsPermission() ?? true;
    return notifications && exact;
  }

  @override
  Future<void> replaceSchedule({
    required String medicineId,
    required String title,
    required String body,
    required List<DateTime> dates,
    int doseAmount = 1,
    String? profileId,
  }) async {
    await cancelMedicine(medicineId);
    final ids = <int>{};
    for (final date in dates.where((date) => date.isAfter(clock.now()))) {
      final id = _stableId(medicineId, date);
      ids.add(id);
      final labels = await actionLabels?.call() ?? ('Taken', 'Skip');
      await plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(date, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'medicine_reminders',
            'Medicine reminders',
            channelDescription: 'Scheduled medicine reminders',
            importance: Importance.max,
            priority: Priority.high,
            actions: <AndroidNotificationAction>[
              AndroidNotificationAction(
                'taken',
                labels.$1,
                showsUserInterface: false,
                cancelNotification: false,
              ),
              AndroidNotificationAction(
                'skip',
                labels.$2,
                showsUserInterface: false,
                cancelNotification: false,
              ),
            ],
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: _actionPayload(medicineId, date, doseAmount, profileId),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
    _ids[medicineId] = ids;
  }

  String? _actionPayload(String medicineId, DateTime at, int doseAmount,
      String? suppliedProfileId) {
    final profileId =
        suppliedProfileId ?? FirebaseAuth.instance.currentUser?.uid;
    if (profileId == null) return null;
    return encodeDoseRequest(
      DoseLogRequest(
        medicineId: medicineId,
        scheduleId: doseScheduleId(medicineId, at),
        profileId: profileId,
        scheduledAt: at,
        doseAmount: doseAmount,
        loggedBy: profileId,
      ),
    );
  }

  @override
  Future<void> scheduleSnooze({
    required DoseLogRequest request,
    required DateTime snoozedUntil,
  }) async {
    final labels = await actionLabels?.call() ?? ('Taken', 'Skip');
    await plugin.zonedSchedule(
      _stableId(request.medicineId, request.scheduledAt) ^ 0x40000000,
      request.notificationTitle ?? 'Medicine reminder',
      request.notificationBody ?? '',
      tz.TZDateTime.from(snoozedUntil, tz.local),
      NotificationDetails(
          android: AndroidNotificationDetails(
        'medicine_reminders',
        'Medicine reminders',
        importance: Importance.max,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction('taken', labels.$1,
              showsUserInterface: false),
          AndroidNotificationAction('skip', labels.$2,
              showsUserInterface: false),
        ],
      )),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: encodeDoseRequest(request),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  @override
  Future<void> cancelMedicine(String medicineId) async {
    final ids = <int>{...?_ids.remove(medicineId)};
    // Resolve IDs from the stored payload too, so edits after process restart
    // can cancel notifications whose IDs are no longer in this instance map.
    final pending = await plugin.pendingNotificationRequests();
    for (final request in pending) {
      final payloadMedicineId = request.payload?.split('|').first;
      if (payloadMedicineId == medicineId) ids.add(request.id);
    }
    for (final id in ids) {
      await plugin.cancel(id);
    }
  }

  @override
  Future<void> cancelAll() async {
    await plugin.cancelAll();
    _ids.clear();
  }

  @override
  Future<void> cancelNotification(
      {required String medicineId, required DateTime at}) async {
    final id = _stableId(medicineId, at);
    await plugin.cancel(id);
    await plugin.cancel(id ^ 0x40000000);
    final ids = _ids.putIfAbsent(medicineId, () => <int>{});
    ids.remove(id);
    if (ids.isEmpty) _ids.remove(medicineId);
  }
}
