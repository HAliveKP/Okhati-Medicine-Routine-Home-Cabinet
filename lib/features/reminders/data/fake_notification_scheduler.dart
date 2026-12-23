import '../domain/repositories/notification_scheduler.dart';
import '../domain/models/dose_log_request.dart';

class FakeNotificationScheduler implements NotificationScheduler {
  final Map<String, List<DateTime>> schedules = {};
  @override
  Future<void> initialize() async {}
  @override
  Future<void> rescheduleAll(List<MedicineSchedule> values) async {
    schedules
      ..clear()
      ..addEntries(
          values.map((item) => MapEntry(item.id, List.of(item.dates))));
  }

  @override
  Future<bool> requestPermissions() async => true;
  @override
  Future<void> replaceSchedule(
          {required String medicineId,
          required String title,
          required String body,
          required List<DateTime> dates,
          int doseAmount = 1,
          String? profileId}) async =>
      schedules[medicineId] = List.of(dates);
  @override
  Future<void> scheduleSnooze(
      {required DoseLogRequest request, required DateTime snoozedUntil}) async {
    schedules
        .putIfAbsent(request.medicineId, () => <DateTime>[])
        .add(snoozedUntil);
  }

  @override
  Future<void> cancelMedicine(String medicineId) async =>
      schedules.remove(medicineId);
  @override
  Future<void> cancelAll() async => schedules.clear();

  @override
  Future<void> cancelNotification(
      {required String medicineId, required DateTime at}) async {
    final dates = schedules[medicineId];
    if (dates == null) return;
    dates.removeWhere((d) =>
        d.year == at.year &&
        d.month == at.month &&
        d.day == at.day &&
        d.hour == at.hour &&
        d.minute == at.minute);
    if (dates.isEmpty) schedules.remove(medicineId);
  }
}
