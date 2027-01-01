import '../../history/domain/models/dose_log.dart' as history;
import '../../medicine/domain/models/medicine.dart';
import '../domain/models/dose_log_request.dart';

/// A dose that is eligible to be marked as missed.
class MissableDose {
  const MissableDose({
    required this.medicineId,
    required this.medicineName,
    required this.medicineStrength,
    required this.doseId,
    required this.scheduledAt,
    required this.doseAmount,
  });

  final String medicineId;
  final String medicineName;
  final String medicineStrength;

  /// Stable document ID, equal to `doseScheduleId(medicineId, scheduledAt)`.
  final String doseId;
  final DateTime scheduledAt;
  final int doseAmount;
}

/// Pure domain service — no Flutter or Firebase imports.
///
/// Given the current list of medicines, their existing dose logs and the
/// current clock time, determines which scheduled slots are eligible to be
/// recorded as missed.
///
/// A slot is eligible when **all** of the following hold:
/// 1. `scheduledAt + 60 min <= now` (grace period has elapsed).
/// 2. `medicine.isReminderDueAt(scheduledAt)` is true (schedule active,
///    correct day-of-week, correct time).
/// 3. `medicine.shouldMarkMissedAt(scheduledAt)` is true (not paused at that
///    time).
/// 4. `scheduledAt` is not before `medicine.courseStartDate` (if set).
/// 5. No existing log with status taken / skipped / missed exists for that
///    `doseId`.
/// 6. If a snoozed log exists for that `doseId` and its `snoozedUntil` is in
///    the future, the slot is not yet eligible.
class MissedDoseChecker {
  const MissedDoseChecker();

  /// Returns the list of doses that should be marked missed.
  ///
  /// [medicines] — all medicines for the profile.
  /// [existingLogs] — dose logs already written (any date range covering the
  ///   look-back window should be provided).
  /// [now] — current time (injected for testability).
  /// [lookbackDays] — how many calendar days back to scan (default 90).
  List<MissableDose> findMissableDoses(
    List<Medicine> medicines,
    List<history.DoseLog> existingLogs,
    DateTime now, {
    int lookbackDays = 90,
  }) {
    // Build a fast lookup of existing logs by doseId.
    final Map<String, history.DoseLog> logById = <String, history.DoseLog>{
      for (final history.DoseLog log in existingLogs)
        if (log.doseId != null) log.doseId!: log,
    };

    final DateTime windowStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: lookbackDays));

    final List<MissableDose> result = <MissableDose>[];

    for (final Medicine medicine in medicines) {
      if (medicine.reminderTimes.isEmpty || medicine.reminderDays.isEmpty) {
        continue;
      }

      // Earliest allowed scheduled time for this medicine.
      final DateTime? courseStart = medicine.courseStartDate;
      final DateTime effectiveStart =
          courseStart != null ? _dayOnly(courseStart) : windowStart;
      final DateTime scanStart =
          effectiveStart.isAfter(windowStart) ? effectiveStart : windowStart;

      for (int d = 0; d <= lookbackDays; d++) {
        final DateTime day = _dayOnly(now).subtract(Duration(days: d));
        if (day.isBefore(scanStart)) break;

        for (final String time in medicine.reminderTimes) {
          final DateTime? scheduledAt = _scheduledAt(day, time);
          if (scheduledAt == null) continue;

          // Grace period: must be at least 60 minutes in the past.
          if (now.isBefore(scheduledAt.add(const Duration(minutes: 60)))) {
            continue;
          }

          // Schedule must be active (course dates, days-of-week, times).
          if (!medicine.isReminderDueAt(scheduledAt)) continue;

          // Must not be paused at the scheduled time.
          if (!medicine.shouldMarkMissedAt(scheduledAt)) continue;

          // Check for an existing log.
          final String doseId = doseScheduleId(medicine.id, scheduledAt);
          final history.DoseLog? existingLog = logById[doseId];

          if (existingLog != null) {
            final history.DoseStatus status = existingLog.status;

            // Skip if already terminal (taken / skipped / already missed).
            if (status == history.DoseStatus.taken ||
                status == history.DoseStatus.skipped ||
                status == history.DoseStatus.missed) {
              continue;
            }

            // A snoozed log whose snoozedUntil has NOT yet expired means the
            // reminder is still active — do not mark it missed yet.
            if (status == history.DoseStatus.snoozed) {
              final DateTime? snoozedUntil = existingLog.snoozedUntil;
              if (snoozedUntil != null && snoozedUntil.isAfter(now)) {
                continue;
              }
              // snoozedUntil has elapsed → fall through and mark missed if
              // the 60-min grace from scheduledAt has passed (already checked).
            }
          }

          result.add(
            MissableDose(
              medicineId: medicine.id,
              medicineName: medicine.name,
              medicineStrength: medicine.strength,
              doseId: doseId,
              scheduledAt: scheduledAt,
              doseAmount: medicine.doseAmount,
            ),
          );
        }
      }
    }

    return result;
  }

  DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

  DateTime? _scheduledAt(DateTime day, String time) {
    final List<String> parts = time.split(':');
    if (parts.length != 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour > 23 ||
        minute > 59 ||
        hour < 0 ||
        minute < 0) {
      return null;
    }
    return DateTime(day.year, day.month, day.day, hour, minute);
  }
}
