import '../../medicine/domain/models/medicine.dart';
import '../domain/reminder_scheduler.dart';

class ScheduledReminder {
  const ScheduledReminder({
    required this.medicineId,
    required this.time,
    required this.scheduledAt,
  });

  final String medicineId;
  final String time;
  final DateTime scheduledAt;
}

/// In-memory scheduler for development and tests. A platform notification
/// adapter can implement [ReminderScheduler] when one is selected.
class MockReminderScheduler implements ReminderScheduler {
  final List<ScheduledReminder> scheduled = <ScheduledReminder>[];
  final Map<String, DateTime?> pendingResumeDates = <String, DateTime?>{};

  @override
  Future<void> pauseMedicine(
    String medicineId, {
    required DateTime from,
    DateTime? resumeAt,
  }) async {
    scheduled.removeWhere(
      (ScheduledReminder item) =>
          item.medicineId == medicineId && !item.scheduledAt.isBefore(from),
    );
    pendingResumeDates[medicineId] = resumeAt;
  }

  @override
  Future<void> resumeMedicine(
    Medicine medicine, {
    required DateTime from,
  }) async {
    pendingResumeDates.remove(medicine.id);
    await _scheduleNext(medicine, from: from);
  }

  @override
  Future<void> replaceFutureReminders(
    Medicine medicine, {
    required DateTime from,
  }) async {
    scheduled.removeWhere(
      (ScheduledReminder item) =>
          item.medicineId == medicine.id && !item.scheduledAt.isBefore(from),
    );
    if (medicine.remindersPaused) return;
    await _scheduleNext(medicine, from: from);
  }

  Future<void> _scheduleNext(
    Medicine medicine, {
    required DateTime from,
  }) async {
    if (medicine.remindersPaused) return;
    final Set<DateTime> existing = scheduled
        .where((ScheduledReminder item) => item.medicineId == medicine.id)
        .map((ScheduledReminder item) => item.scheduledAt)
        .toSet();
    for (final String time in medicine.reminderTimes.toSet()) {
      final List<String> parts = time.split(':');
      if (parts.length != 2) continue;
      final int? hour = int.tryParse(parts[0]);
      final int? minute = int.tryParse(parts[1]);
      if (hour == null || minute == null || hour > 23 || minute > 59) continue;
      DateTime next = DateTime(from.year, from.month, from.day, hour, minute);
      while (!next.isAfter(from)) {
        next = next.add(const Duration(days: 1));
      }
      if (existing.add(next)) {
        scheduled.add(
          ScheduledReminder(
            medicineId: medicine.id,
            time: time,
            scheduledAt: next,
          ),
        );
      }
    }
  }
}
