import '../domain/repositories/notification_scheduler.dart';

class FakeNotificationScheduler implements NotificationScheduler {
  final Map<String, List<DateTime>> schedules = {};
  @override
  Future<void> initialize() async {}
  @override
  Future<void> rescheduleAll(List<MedicineSchedule> values) async {
    schedules
      ..clear()
      ..addEntries(values.map((item) => MapEntry(item.id, List.of(item.dates))));
  }
  @override
  Future<bool> requestPermissions() async => true;
  @override
  Future<void> replaceSchedule({required String medicineId, required String title, required String body, required List<DateTime> dates}) async => schedules[medicineId] = List.of(dates);
  @override
  Future<void> cancelMedicine(String medicineId) async => schedules.remove(medicineId);
  @override
  Future<void> cancelAll() async => schedules.clear();
}
