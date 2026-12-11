import '../../medicine/domain/models/medicine.dart';

/// Scheduling boundary used by medicine reminder actions.
abstract interface class ReminderScheduler {
  /// Cancels this medicine's reminders from [from] onward. Implementations
  /// should arrange a resume at [resumeAt] when a date is supplied.
  Future<void> pauseMedicine(
    String medicineId, {
    required DateTime from,
    DateTime? resumeAt,
  });

  Future<void> resumeMedicine(Medicine medicine, {required DateTime from});

  /// Replaces upcoming reminders from [from], preserving past notifications
  /// and dose history.
  Future<void> replaceFutureReminders(
    Medicine medicine, {
    required DateTime from,
  });
}
