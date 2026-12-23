import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart' as history;
import 'package:okhati/features/medicine/domain/models/medicine.dart';
import 'package:okhati/features/medicine/domain/models/medicine_status.dart';
import 'package:okhati/features/reminders/domain/missed_dose_checker.dart';
import 'package:okhati/features/reminders/domain/models/dose_log_request.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Medicine _medicine({
  String id = 'm1',
  String name = 'Amoxicillin',
  String strength = '500 mg',
  List<String> reminderTimes = const ['08:00'],
  Set<int> reminderDays = const {0, 1, 2, 3, 4, 5, 6},
  bool remindersPaused = false,
  DateTime? courseStartDate,
  DateTime? courseEndDate,
  DateTime? pausedAt,
  DateTime? remindersResumeAt,
  int doseAmount = 1,
}) =>
    Medicine(
      id: id,
      name: name,
      strength: strength,
      quantity: 10,
      expiryDate: DateTime(2099),
      status: MedicineStatus.good,
      reminderTimes: reminderTimes,
      reminderDays: reminderDays,
      remindersPaused: remindersPaused,
      courseStartDate: courseStartDate,
      courseEndDate: courseEndDate,
      pausedAt: pausedAt,
      remindersResumeAt: remindersResumeAt,
      doseAmount: doseAmount,
    );

history.DoseLog _log({
  required String doseId,
  required history.DoseStatus status,
  DateTime? snoozedUntil,
}) =>
    history.DoseLog(
      id: 'log_$doseId',
      profileId: 'p1',
      medicineId: 'm1',
      medicineName: 'Amoxicillin',
      medicineStrength: '500 mg',
      scheduledAt: DateTime(2026, 1, 1, 8, 0),
      status: status,
      doseId: doseId,
      snoozedUntil: snoozedUntil,
    );

String _doseId(DateTime scheduledAt) =>
    doseScheduleId('m1', scheduledAt);

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  const MissedDoseChecker checker = MissedDoseChecker();

  // US16-01: a dose 61 minutes past scheduled with no log → missable
  test('us16_eligible_dose_is_marked_missed', () {
    // Monday, 09:01 → 08:00 dose is 61 minutes in the past
    final DateTime now = DateTime(2026, 1, 5, 9, 1); // Monday
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);

    final result = checker.findMissableDoses(
      [_medicine()],
      const [],
      now,
    );

    expect(result, hasLength(greaterThanOrEqualTo(1)));
    expect(result.any((d) => d.doseId == doseId), isTrue);
  });

  // US16-02: dose 59 minutes past scheduled → NOT missable yet
  test('us16_dose_within_60_min_not_missed', () {
    final DateTime now = DateTime(2026, 1, 5, 8, 59); // 59 min after 08:00
    // courseStartDate = today so we only check today's slot
    final med = _medicine(
      courseStartDate: DateTime(2026, 1, 5),
    );
    final result = checker.findMissableDoses([med], const [], now);
    expect(result, isEmpty);
  });

  // US16-03: paused medicine → not missable
  test('us16_paused_medicine_not_missed', () {
    final DateTime now = DateTime(2026, 1, 5, 10, 0);
    // pausedAt before the entire 90-day window so ALL doses are after the pause
    final med = _medicine(
      remindersPaused: true,
      // courseStartDate restricts scan to only recent days
      courseStartDate: DateTime(2026, 1, 1),
      // pausedAt before courseStartDate so all doses after courseStart are paused
      pausedAt: DateTime(2025, 12, 31),
    );
    final result = checker.findMissableDoses([med], const [], now);
    expect(result, isEmpty);
  });

  // US16-04: taken log exists → not missable
  test('us16_already_taken_not_missed', () {
    final DateTime now = DateTime(2026, 1, 5, 10, 0);
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);

    final result = checker.findMissableDoses(
      [_medicine()],
      [_log(doseId: doseId, status: history.DoseStatus.taken)],
      now,
    );
    expect(result.any((d) => d.doseId == doseId), isFalse);
  });

  // US16-05: skipped log exists → not missable
  test('us16_already_skipped_not_missed', () {
    final DateTime now = DateTime(2026, 1, 5, 10, 0);
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);

    final result = checker.findMissableDoses(
      [_medicine()],
      [_log(doseId: doseId, status: history.DoseStatus.skipped)],
      now,
    );
    expect(result.any((d) => d.doseId == doseId), isFalse);
  });

  // US16-06: missed log already exists → no duplicate
  test('us16_already_missed_not_duplicated', () {
    final DateTime now = DateTime(2026, 1, 5, 10, 0);
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);

    final result = checker.findMissableDoses(
      [_medicine()],
      [_log(doseId: doseId, status: history.DoseStatus.missed)],
      now,
    );
    expect(result.any((d) => d.doseId == doseId), isFalse);
  });

  // US16-07: dose before courseStartDate → not missable
  test('us16_before_course_start_not_missed', () {
    // Course starts tomorrow; scheduled dose is today.
    final DateTime now = DateTime(2026, 1, 5, 10, 0);
    final med = _medicine(
      courseStartDate: DateTime(2026, 1, 6), // tomorrow
    );
    final result = checker.findMissableDoses([med], const [], now);
    // Today's dose is before the course start → should not be in result
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);
    expect(result.any((d) => d.doseId == doseId), isFalse);
  });

  // US16-08: dose 2 days ago with no log → missable
  test('us16_past_days_included', () {
    final DateTime now = DateTime(2026, 1, 7, 10, 0);
    final DateTime scheduledAt2DaysAgo = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt2DaysAgo);

    final result = checker.findMissableDoses(
      [_medicine()],
      const [],
      now,
    );
    expect(result.any((d) => d.doseId == doseId), isTrue);
  });

  // US16-09: snoozed dose whose snoozedUntil is in the future → not missable
  test('us16_snoozed_dose_not_missed_while_active', () {
    final DateTime now = DateTime(2026, 1, 5, 9, 1);
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);
    final DateTime snoozedUntil = now.add(const Duration(minutes: 10));

    final result = checker.findMissableDoses(
      [_medicine()],
      [
        _log(
          doseId: doseId,
          status: history.DoseStatus.snoozed,
          snoozedUntil: snoozedUntil,
        )
      ],
      now,
    );
    expect(result.any((d) => d.doseId == doseId), isFalse);
  });

  // US16-10: snoozed dose whose snoozedUntil has passed → missable
  test('us16_snoozed_dose_becomes_missed_after_expiry', () {
    final DateTime now = DateTime(2026, 1, 5, 11, 0);
    final DateTime scheduledAt = DateTime(2026, 1, 5, 8, 0);
    final String doseId = _doseId(scheduledAt);
    // snoozedUntil was 2 hours ago — both grace window (60 min from scheduledAt)
    // and snooze have elapsed.
    final DateTime snoozedUntil = now.subtract(const Duration(hours: 2));

    final result = checker.findMissableDoses(
      [_medicine()],
      [
        _log(
          doseId: doseId,
          status: history.DoseStatus.snoozed,
          snoozedUntil: snoozedUntil,
        )
      ],
      now,
    );
    expect(result.any((d) => d.doseId == doseId), isTrue);
  });
}
