import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/medicine/domain/models/medicine.dart';
import 'package:okhati/features/medicine/domain/models/medicine_status.dart';
import 'package:okhati/features/reminders/domain/medicine_reminder_planner.dart';

void main() {
  const MedicineReminderPlanner planner = MedicineReminderPlanner();
  final DateTime now = DateTime(2026, 12, 9, 9);

  test('same-time reminders have distinct stable IDs per medicine', () {
    final Medicine first = _medicine('medicine-a');
    final Medicine second = _medicine('medicine-b');

    final List<MedicineReminderPlan> firstPlans = planner.plan(
      userId: 'user-1',
      medicines: <Medicine>[first, second],
      now: now,
    );
    final List<MedicineReminderPlan> repeatedPlans = planner.plan(
      userId: 'user-1',
      medicines: <Medicine>[first, second],
      now: now,
    );

    expect(firstPlans, hasLength(2));
    expect(firstPlans.map((plan) => plan.id).toSet(), hasLength(2));
    expect(
      firstPlans.map((plan) => plan.id).toList(),
      repeatedPlans.map((plan) => plan.id).toList(),
    );
    expect(firstPlans.map((plan) => plan.scheduledAt.hour), everyElement(10));
  });

  test('editing one schedule leaves the other medicine unchanged', () {
    final Medicine first = _medicine('medicine-a');
    final Medicine second = _medicine('medicine-b');
    final List<MedicineReminderPlan> before = planner.plan(
      userId: 'user-1',
      medicines: <Medicine>[first, second],
      now: now,
    );
    final Medicine changedFirst = first.copyWith(
      reminderTimes: const <String>['11:00'],
    );
    final List<MedicineReminderPlan> after = planner.plan(
      userId: 'user-1',
      medicines: <Medicine>[changedFirst, second],
      now: now,
    );

    final MedicineReminderPlan oldSecond = before.singleWhere(
      (plan) => plan.medicine.id == second.id,
    );
    final MedicineReminderPlan newSecond = after.singleWhere(
      (plan) => plan.medicine.id == second.id,
    );
    expect(oldSecond.id, newSecond.id);
    expect(oldSecond.scheduledAt, newSecond.scheduledAt);
    expect(
      after
          .singleWhere((plan) => plan.medicine.id == first.id)
          .scheduledAt
          .hour,
      11,
    );
  });

  test('paused, removed and ended medicine schedules are omitted', () {
    final Medicine active = _medicine('active');
    final Medicine paused = _medicine('paused').copyWith(remindersPaused: true);
    final Medicine ended = _medicine('ended').copyWith(
      courseEndDate: DateTime(2026, 12, 8),
    );

    final List<MedicineReminderPlan> plans = planner.plan(
      userId: 'user-1',
      medicines: <Medicine>[active, paused, ended],
      now: now,
    );

    expect(plans, hasLength(1));
    expect(plans.single.medicine.id, active.id);
  });

  test('finite course plans only future occurrences through its end date', () {
    final Medicine finite = _medicine('finite').copyWith(
      reminderDays: const <int>{0, 1, 2, 3, 4, 5, 6},
      courseEndDate: DateTime(2026, 12, 11),
    );

    final List<MedicineReminderPlan> plans = planner.plan(
      userId: 'user-1',
      medicines: <Medicine>[finite],
      now: now,
    );

    expect(plans, hasLength(3));
    expect(plans.every((plan) => !plan.repeatsWeekly), isTrue);
    expect(plans.map((plan) => plan.scheduledAt.day), <int>[9, 10, 11]);
  });
}

Medicine _medicine(String id) => Medicine(
      id: id,
      name: id,
      strength: '10 mg',
      quantity: 10,
      expiryDate: DateTime(2027, 1, 1),
      status: MedicineStatus.good,
      reminderTimes: const <String>['10:00'],
      reminderDays: const <int>{2},
      courseStartDate: DateTime(2026, 12, 1),
    );
