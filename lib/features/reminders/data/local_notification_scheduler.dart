import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../domain/repositories/notification_scheduler.dart';
import '../../../core/utils/clock.dart';

class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler(this.plugin, this.clock);
  final FlutterLocalNotificationsPlugin plugin;
  final Clock clock;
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
      );
    }
  }

  @override
  Future<bool> requestPermissions() async {
    final android = plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final notifications = await android?.requestNotificationsPermission() ?? true;
    final exact = await android?.requestExactAlarmsPermission() ?? true;
    return notifications && exact;
  }

  @override
  Future<void> replaceSchedule({
    required String medicineId,
    required String title,
    required String body,
    required List<DateTime> dates,
  }) async {
    await cancelMedicine(medicineId);
    final ids = <int>{};
    for (final date in dates.where((date) => date.isAfter(clock.now()))) {
      final id = _stableId(medicineId, date);
      ids.add(id);
      await plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(date, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'medicine_reminders',
            'Medicine reminders',
            channelDescription: 'Scheduled medicine reminders',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: medicineId,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
    _ids[medicineId] = ids;
  }

  @override
  Future<void> cancelMedicine(String medicineId) async {
    for (final id in _ids.remove(medicineId) ?? <int>{}) {
      await plugin.cancel(id);
    }
  }
  @override
  Future<void> cancelAll() async { await plugin.cancelAll(); _ids.clear(); }

  @override
  Future<void> cancelNotification({required String medicineId, required DateTime at}) async {
    final id = _stableId(medicineId, at);
    await plugin.cancel(id);
    final ids = _ids.putIfAbsent(medicineId, () => <int>{});
    ids.remove(id);
    if (ids.isEmpty) _ids.remove(medicineId);
  }
}
