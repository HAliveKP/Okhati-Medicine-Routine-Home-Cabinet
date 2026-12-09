import '../../../medicine/domain/models/medicine.dart';

abstract interface class NotificationScheduler {
  Future<bool> requestPermissions();
  Future<void> initialize();
  Future<void> rescheduleAll(List<MedicineSchedule> schedules);
  Future<void> replaceSchedule({required String medicineId, required String title, required String body, required List<DateTime> dates});
  /// Cancels the single notification for one scheduled dose [at].
  Future<void> cancelNotification({required String medicineId, required DateTime at});
  Future<void> cancelMedicine(String medicineId);
  Future<void> cancelAll();
}

class MedicineSchedule {
  const MedicineSchedule({required this.id, required this.title, required this.body, required this.dates});
  final String id;
  final String title;
  final String body;
  final List<DateTime> dates;
}
