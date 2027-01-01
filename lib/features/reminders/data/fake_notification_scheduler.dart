import '../../medicine/domain/models/medicine.dart';
import '../domain/models/dose_log_request.dart';
import '../domain/reminder_scheduler.dart';
import '../domain/repositories/notification_scheduler.dart';

class FakeNotificationScheduler
    implements NotificationScheduler, ReminderScheduler {
  final Map<String, List<DateTime>> schedules = {};
  final Map<String, Map<DateTime, DateTime>> snoozes = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<void> rescheduleAll(List<MedicineSchedule> values) async {
    schedules
      ..clear()
      ..addEntries(
        values.map((item) => MapEntry(item.id, List.of(item.dates))),
      );
    snoozes.clear();
  }

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> replaceSchedule({
    required String medicineId,
    required String title,
    required String body,
    required List<DateTime> dates,
    int doseAmount = 1,
    String? profileId,
  }) async {
    schedules[medicineId] = List.of(dates);
    snoozes.remove(medicineId);
  }

  @override
  Future<void> scheduleSnooze({
    required DoseLogRequest request,
    required DateTime snoozedUntil,
  }) async {
    final dates = schedules.putIfAbsent(request.medicineId, () => <DateTime>[]);
    final medicineSnoozes =
        snoozes.putIfAbsent(request.medicineId, () => <DateTime, DateTime>{});
    final DateTime? previousSnooze = medicineSnoozes[request.scheduledAt];
    dates.removeWhere(
      (date) =>
          _sameMinute(date, request.scheduledAt) ||
          (previousSnooze != null && _sameMinute(date, previousSnooze)) ||
          _sameMinute(date, snoozedUntil),
    );
    medicineSnoozes[request.scheduledAt] = snoozedUntil;
    dates.add(snoozedUntil);
  }

  @override
  Future<void> cancelMedicine(String medicineId) async {
    schedules.remove(medicineId);
    snoozes.remove(medicineId);
  }

  @override
  Future<void> cancelAll() async {
    schedules.clear();
    snoozes.clear();
  }

  @override
  Future<void> cancelNotification({
    required String medicineId,
    required DateTime at,
  }) async {
    final medicineSnoozes = snoozes[medicineId];
    DateTime? matchedKey;
    DateTime? snoozedUntil;
    if (medicineSnoozes != null) {
      for (final entry in medicineSnoozes.entries) {
        if (_sameMinute(entry.key, at)) {
          matchedKey = entry.key;
          snoozedUntil = entry.value;
          break;
        }
      }
      if (matchedKey != null) {
        medicineSnoozes.remove(matchedKey);
        if (medicineSnoozes.isEmpty) snoozes.remove(medicineId);
      }
    }

    final dates = schedules[medicineId];
    if (dates == null) return;
    dates.removeWhere(
      (d) =>
          _sameMinute(d, at) ||
          (snoozedUntil != null && _sameMinute(d, snoozedUntil)),
    );
    if (dates.isEmpty) schedules.remove(medicineId);
  }

  @override
  Future<void> pauseMedicine(
    String medicineId, {
    required DateTime from,
    DateTime? resumeAt,
  }) async {
    await cancelMedicine(medicineId);
  }

  @override
  Future<void> resumeMedicine(
    Medicine medicine, {
    required DateTime from,
  }) async {
    await replaceFutureReminders(medicine, from: from);
  }

  @override
  Future<void> replaceFutureReminders(
    Medicine medicine, {
    required DateTime from,
  }) async {
    if (medicine.remindersPaused || !medicine.alarmEnabled) {
      await cancelMedicine(medicine.id);
      return;
    }
    final dates = <DateTime>[];
    for (int offset = 0; offset < 30; offset++) {
      final day = DateTime(from.year, from.month, from.day + offset);
      if (!medicine.isScheduleActiveAt(day) ||
          !medicine.reminderDays.contains(day.weekday - 1)) {
        continue;
      }
      for (final time in medicine.reminderTimes.toSet()) {
        final parts = time.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null || hour > 23 || minute > 59) {
          continue;
        }
        final candidate = DateTime(day.year, day.month, day.day, hour, minute);
        if (candidate.isAfter(from)) {
          dates.add(candidate);
        }
      }
    }
    dates.sort();
    await replaceSchedule(
      medicineId: medicine.id,
      title: medicine.name,
      body: medicine.doseInstruction ?? medicine.strength,
      dates: dates,
      doseAmount: medicine.doseAmount,
    );
  }

  bool _sameMinute(DateTime a, DateTime b) =>
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day &&
      a.hour == b.hour &&
      a.minute == b.minute;
}
