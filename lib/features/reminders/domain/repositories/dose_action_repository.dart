import '../models/dose_log_request.dart';

/// Records an action against one scheduled dose.
abstract interface class DoseActionRepository {
  /// Returns false when this scheduled dose has already been logged.
  Future<bool> recordTaken(DoseLogRequest request);

  Future<bool> recordSkipped(DoseLogRequest request);

  /// Saves or updates a snooze for this dose without changing medicine stock.
  /// Returns false when the dose has already been taken or skipped.
  Future<bool> recordSnoozed(
    DoseLogRequest request, {
    required DateTime snoozedUntil,
  });

  /// Reverses a taken dose and restores stock at most once.
  Future<bool> undoTaken(DoseLogRequest request);
}
