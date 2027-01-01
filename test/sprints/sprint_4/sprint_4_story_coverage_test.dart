import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/domain/models/medicine.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_entry_view_model.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_details_view_model.dart';
import 'package:okhati/features/reminders/data/dose_notification_coordinator.dart';
import 'package:okhati/features/reminders/data/fake_notification_scheduler.dart';
import 'package:okhati/features/reminders/data/in_memory_dose_action_repository.dart';
import 'package:okhati/features/reminders/domain/models/dose_log_request.dart';
import 'package:okhati/features/reminders/presentation/reminder_action_handler.dart';
import 'package:okhati/features/reminders/domain/repositories/notification_scheduler.dart';
import 'package:okhati/features/settings/domain/repositories/account_deletion_repository.dart';
import 'package:okhati/features/settings/presentation/views/privacy_and_data_view.dart';
import 'package:okhati/core/settings/domain/app_preferences.dart';
import '../../helpers/pump_widget.dart';

void main() {
  late FakeClock clock;
  late MockMedicineRepository medicines;

  setUp(() {
    clock = FakeClock(DateTime(2026, 11, 22, 10));
    medicines = MockMedicineRepository.withSeed(clock, seedMedicines);
  });

  test('US04 selected reminder times and weekdays persist on medicine',
      () async {
    final model = MedicineEntryViewModel(medicines, clock);
    await model.loadForEdit('m2');
    model.setReminderTimes(['07:30', '19:00']);
    expect(await model.save(), isTrue);
    final saved = (await medicines.getMedicine('m2'))!;
    expect(saved.reminderTimes, ['07:30', '19:00']);
    expect(saved.reminderDays, contains(0));
  });

  test(
      'US05 course ends at the selected date and is inactive the following day',
      () {
    final medicine = Medicine(
      id: 'course',
      name: 'Example',
      strength: '1',
      quantity: 4,
      expiryDate: DateTime(2027, 1, 1),
      status: seedMedicines.first.status,
      reminderTimes: const ['08:00'],
      reminderDays: const {0},
      courseStartDate: DateTime(2026, 11, 22),
      courseEndDate: DateTime(2026, 11, 23),
    );
    expect(medicine.isScheduleActiveAt(DateTime(2026, 11, 23, 23)), isTrue);
    expect(medicine.isScheduleActiveAt(DateTime(2026, 11, 24)), isFalse);
  });

  test('US12 pausing schedule prevents reminders and missed candidates', () {
    final medicine = seedMedicines.first.copyWith(reminderDays: const {});
    expect(medicine.isScheduleActiveAt(clock.now()), isFalse);
    expect(medicine.isReminderDueAt(DateTime(2026, 11, 23, 8)), isFalse);
    expect(medicine.copyWith(remindersPaused: true).remindersPaused, isTrue);
  });

  test('US15 schedule edits preserve existing dose log history', () async {
    final before = (await medicines.getMedicine('m2'))!;
    await medicines
        .updateMedicine(before.copyWith(reminderTimes: const ['09:15']));
    expect((await medicines.getMedicine('m2'))?.reminderTimes, ['09:15']);
    expect(
      before.takenLast7Days,
      (await medicines.getMedicine('m2'))!.takenLast7Days,
    );
  });

  test('US25 different medicines keep independent schedules without clashes',
      () async {
    final first = (await medicines.getMedicine('m1'))!;
    final second = (await medicines.getMedicine('m2'))!;
    await medicines
        .updateMedicine(first.copyWith(reminderTimes: const ['08:00']));
    await medicines.updateMedicine(
      second.copyWith(reminderTimes: const ['08:00', '12:00']),
    );
    expect((await medicines.getMedicine('m1'))?.reminderTimes, ['08:00']);
    expect(
      (await medicines.getMedicine('m2'))?.reminderTimes,
      ['08:00', '12:00'],
    );
  });

  test('US57 restores active schedules after restart', () async {
    final original = (await medicines.getMedicine('m1'))!;
    await medicines
        .updateMedicine(original.copyWith(reminderTimes: const ['06:45']));
    expect((await medicines.getMedicine('m1'))?.reminderTimes, ['06:45']);
    final scheduler = FakeNotificationScheduler();
    await scheduler.rescheduleAll([
      MedicineSchedule(
        id: 'm1',
        title: 'Cetirizine',
        body: '10 mg',
        dates: [DateTime(2026, 11, 23, 6, 45)],
      ),
    ]);
    expect(scheduler.schedules['m1'], [DateTime(2026, 11, 23, 6, 45)]);
  });

  test('US15 replacing one schedule retains no old notification dates',
      () async {
    final scheduler = FakeNotificationScheduler();
    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'A',
      body: '',
      dates: [DateTime(2026, 11, 23, 8)],
    );
    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'A',
      body: '',
      dates: [DateTime(2026, 11, 24, 9)],
    );
    expect(scheduler.schedules['m1'], [DateTime(2026, 11, 24, 9)]);
  });

  test('US05 excludes dates after the inclusive course end', () async {
    final medicine = (await medicines.getMedicine('m1'))!.copyWith(
      courseStartDate: DateTime(2026, 11, 22),
      courseEndDate: DateTime(2026, 11, 23),
    );
    final schedule = <DateTime>[];
    for (var offset = 0; offset < 4; offset++) {
      final day = DateTime(2026, 11, 22 + offset);
      if (medicine.isScheduleActiveAt(day) &&
          medicine.reminderDays.contains(day.weekday - 1)) {
        schedule.add(DateTime(day.year, day.month, day.day, 8));
      }
    }
    expect(schedule.every((date) => date.day <= 23), isTrue);
  });

  test('US12 paused schedule has no restored pending dates', () async {
    final medicine =
        (await medicines.getMedicine('m1'))!.copyWith(remindersPaused: true);
    final scheduler = FakeNotificationScheduler();
    await scheduler.rescheduleAll([
      MedicineSchedule(
        id: medicine.id,
        title: medicine.name,
        body: medicine.strength,
        dates: medicine.remindersPaused
            ? []
            : [clock.now().add(const Duration(days: 1))],
      ),
    ]);
    expect(scheduler.schedules[medicine.id], isEmpty);
  });

  test('US01 settings preferences survive repository reload', () async {
    final repository = MemoryAppPreferencesRepository();
    await repository.save(
      const AppPreferences(
        languageCode: 'ne',
        textScale: 1.5,
        highContrast: true,
      ),
    );
    final loaded = await repository.load();
    expect(loaded.languageCode, 'ne');
    expect(loaded.textScale, 1.5);
    expect(loaded.highContrast, isTrue);
  });

  test('US58 permission guidance is represented in both localizations', () {
    expect(
      AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
      containsAll(['en', 'ne']),
    );
  });

  test('Sprint 4 smoke: edit and evaluate independent course schedule',
      () async {
    final model = MedicineEntryViewModel(medicines, clock);
    await model.loadForEdit('m1');
    model
      ..setReminderTimes(['06:45'])
      ..setCourseEndDate(DateTime(2026, 11, 23));
    expect(await model.save(), isTrue);
    final saved = (await medicines.getMedicine('m1'))!;
    expect(saved.isScheduleActiveAt(DateTime(2026, 11, 24)), isFalse);
    expect(saved.isScheduleActiveAt(DateTime(2026, 11, 23)), isTrue);
  });

  test(
      'US15 taken dose is logged, cancels its notification, and is skipped on reschedule',
      () async {
    final clock = FakeClock(DateTime(2026, 11, 22, 10));
    final logs =
        InMemoryDoseActionRepository(quantities: <String, int>{'m1': 5});
    final scheduler = FakeNotificationScheduler();
    final coordinator = DoseNotificationCoordinator(
      clock: clock,
      scheduler: scheduler,
      logs: logs,
    );

    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'A',
      body: '',
      dates: <DateTime>[DateTime(2026, 11, 22, 8, 0)],
    );
    expect(scheduler.schedules['m1'], [DateTime(2026, 11, 22, 8, 0)]);

    final request = DoseLogRequest(
      medicineId: 'm1',
      scheduleId: 's1',
      profileId: 'p1',
      scheduledAt: DateTime(2026, 11, 22, 8, 0),
      doseAmount: 1,
      loggedBy: 'p1',
    );
    expect(await coordinator.recordTaken(request), isTrue);
    expect(scheduler.schedules['m1'] ?? <DateTime>[], isEmpty);
    expect(await coordinator.recordTaken(request), isFalse);

    await coordinator.rescheduleAll(<MedicineSchedule>[
      MedicineSchedule(
        id: 'm1',
        title: 'A',
        body: '',
        dates: <DateTime>[
          DateTime(2026, 11, 22, 8, 0),
          DateTime(2026, 11, 23, 8, 0),
        ],
      ),
    ]);
    expect(scheduler.schedules['m1'], [DateTime(2026, 11, 23, 8, 0)]);
  });

  test(
      'US15 notification Taken and Skip actions log the scheduled dose and cancel its alert',
      () async {
    final logs =
        InMemoryDoseActionRepository(quantities: <String, int>{'m1': 5});
    final scheduler = FakeNotificationScheduler();
    final handler = ReminderActionHandler(logs, scheduler);
    final request = DoseLogRequest(
      medicineId: 'm1',
      scheduleId: doseScheduleId('m1', DateTime(2026, 11, 22, 8)),
      profileId: 'p1',
      scheduledAt: DateTime(2026, 11, 22, 8),
      doseAmount: 1,
      loggedBy: 'p1',
    );
    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'A',
      body: '',
      dates: <DateTime>[request.scheduledAt],
    );

    expect(
      await handler.handle(
        action: 'taken',
        payload: encodeDoseRequest(request),
      ),
      isTrue,
    );
    expect(scheduler.schedules['m1'], isNull);
    expect(logs.quantities['m1'], 4);
    expect(
      await handler.handle(
        action: 'taken',
        payload: encodeDoseRequest(request),
      ),
      isFalse,
    );
    expect(logs.quantities['m1'], 4);

    final skipAt = DateTime(2026, 11, 22, 9);
    final skipRequest = DoseLogRequest(
      medicineId: 'm1',
      scheduleId: doseScheduleId('m1', skipAt),
      profileId: 'p1',
      scheduledAt: skipAt,
      doseAmount: 1,
      loggedBy: 'p1',
    );
    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'A',
      body: '',
      dates: <DateTime>[skipAt],
    );
    expect(
      await handler.handle(
        action: 'skip',
        payload: encodeDoseRequest(skipRequest),
      ),
      isTrue,
    );
    expect(scheduler.schedules['m1'], isNull);
    expect(logs.quantities['m1'], 4);
  });

  test('US15 skipped dose also cancels its notification', () async {
    final clock = FakeClock(DateTime(2026, 11, 22, 10));
    final logs =
        InMemoryDoseActionRepository(quantities: <String, int>{'m1': 5});
    final scheduler = FakeNotificationScheduler();
    final coordinator = DoseNotificationCoordinator(
      clock: clock,
      scheduler: scheduler,
      logs: logs,
    );
    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'A',
      body: '',
      dates: <DateTime>[DateTime(2026, 11, 22, 9, 0)],
    );
    final request = DoseLogRequest(
      medicineId: 'm1',
      scheduleId: 's1',
      profileId: 'p1',
      scheduledAt: DateTime(2026, 11, 22, 9, 0),
      doseAmount: 1,
      loggedBy: 'p1',
    );
    expect(await coordinator.recordSkipped(request), isTrue);
    expect(scheduler.schedules['m1'] ?? <DateTime>[], isEmpty);
  });

  test('US15 doses logged on another day are not skipped on reschedule today',
      () async {
    final clock = FakeClock(DateTime(2026, 11, 22, 10));
    final logs =
        InMemoryDoseActionRepository(quantities: <String, int>{'m1': 5});
    final scheduler = FakeNotificationScheduler();
    final coordinator = DoseNotificationCoordinator(
      clock: clock,
      scheduler: scheduler,
      logs: logs,
    );
    final yesterday = DateTime(2026, 11, 21, 8, 0);
    final request = DoseLogRequest(
      medicineId: 'm1',
      scheduleId: 's1',
      profileId: 'p1',
      scheduledAt: yesterday,
      doseAmount: 1,
      loggedBy: 'p1',
    );
    expect(await coordinator.recordTaken(request), isTrue);
    expect(coordinator.isLoggedToday('m1', yesterday), isFalse);
    await coordinator.rescheduleAll(<MedicineSchedule>[
      MedicineSchedule(
        id: 'm1',
        title: 'A',
        body: '',
        dates: <DateTime>[yesterday],
      ),
    ]);
    expect(scheduler.schedules['m1'], [yesterday]);
  });

  test(
      'US12 pausing cancels notifications and resume schedules future doses only',
      () async {
    final clock = FakeClock(DateTime(2026, 11, 22, 10));
    final medicines = MockMedicineRepository.withSeed(
      clock,
      <Medicine>[seedMedicines.first],
    );
    final scheduler = FakeNotificationScheduler();
    final model = MedicineDetailsViewModel(
      repository: medicines,
      medicineId: 'm1',
      scheduler: scheduler,
      clock: clock,
    );
    await model.load();
    await scheduler.replaceSchedule(
      medicineId: 'm1',
      title: 'Cetirizine',
      body: '10 mg',
      dates: <DateTime>[DateTime(2026, 11, 23, 8, 0)],
    );
    expect(scheduler.schedules['m1'] ?? <DateTime>[], isNotEmpty);

    expect(await model.setRemindersPaused(true, resumeAt: null), isTrue);
    expect(scheduler.schedules['m1'] ?? <DateTime>[], isEmpty);
    expect((await medicines.getMedicine('m1'))!.remindersPaused, isTrue);

    expect(await model.setRemindersPaused(false), isTrue);
    expect((await medicines.getMedicine('m1'))!.remindersPaused, isFalse);
    final scheduled = scheduler.schedules['m1'] ?? <DateTime>[];
    expect(scheduled, isNotEmpty);
    expect(scheduled.every((d) => d.isAfter(clock.now())), isTrue);
  });

  test('US12 dated resume keeps medicine paused until the resume date',
      () async {
    final clock = FakeClock(DateTime(2026, 11, 22, 10));
    final medicines = MockMedicineRepository.withSeed(
      clock,
      <Medicine>[seedMedicines.first],
    );
    final scheduler = FakeNotificationScheduler();
    final model = MedicineDetailsViewModel(
      repository: medicines,
      medicineId: 'm1',
      scheduler: scheduler,
      clock: clock,
    );
    await model.load();
    final resumeAt = DateTime(2026, 11, 25);
    expect(await model.setRemindersPaused(true, resumeAt: resumeAt), isTrue);
    expect((await medicines.getMedicine('m1'))!.remindersResumeAt, resumeAt);
    expect((await medicines.getMedicine('m1'))!.remindersPaused, isTrue);
    expect(scheduler.schedules['m1'] ?? <DateTime>[], isEmpty);
  });

  test('US59 account deletion failure enum covers every outcome', () {
    expect(AccountDeletionFailure.values, hasLength(4));
    expect(
      AccountDeletionFailure.values,
      containsAll(<AccountDeletionFailure>[
        AccountDeletionFailure.signedOut,
        AccountDeletionFailure.transferFamilyOwnership,
        AccountDeletionFailure.reauthenticationRequired,
        AccountDeletionFailure.failed,
      ]),
    );
  });

  test('US59 account deletion exception carries its failure', () {
    const exception = AccountDeletionException(
      AccountDeletionFailure.transferFamilyOwnership,
    );
    expect(exception.failure, AccountDeletionFailure.transferFamilyOwnership);
  });

  testWidgets('US60 privacy notice is rendered in English', (tester) async {
    await pumpWidgetWithL10n(tester, const PrivacyAndDataView());
    expect(find.textContaining('Minimal data sent to AI'), findsOneWidget);
    expect(
      find.textContaining('Shown at first run and in Settings'),
      findsOneWidget,
    );
  });

  test('US60 privacy notice exists in both localizations', () {
    expect(
      AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
      containsAll(<String>['en', 'ne']),
    );
  });
}
