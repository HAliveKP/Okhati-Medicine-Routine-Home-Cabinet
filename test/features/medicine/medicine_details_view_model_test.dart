import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/domain/models/medicine.dart';
import 'package:okhati/features/medicine/domain/repositories/medicine_repository.dart';
import 'package:okhati/features/reminders/data/fake_notification_scheduler.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_details_view_model.dart';

void main() {
  late FakeClock clock;
  late MockMedicineRepository repository;

  setUp(() {
    clock = FakeClock(DateTime(2026, 11, 22, 10));
    repository = MockMedicineRepository.withSeed(clock, seedMedicines);
  });

  test('load exposes the medicine', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );

    await viewModel.load();

    expect(viewModel.state.isLoading, isFalse);
    expect(viewModel.state.medicine?.name, 'Amoxicillin');
    expect(viewModel.state.medicine?.quantity, 6);
  });

  test('load of an unknown id finishes without a medicine', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'missing',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );

    await viewModel.load();

    expect(viewModel.state.isLoading, isFalse);
    expect(viewModel.state.medicine, isNull);
  });

  test('markTaken decreases the quantity once per dose', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );
    await viewModel.load();

    expect(await viewModel.markTaken(), isTrue);
    expect(viewModel.state.medicine?.quantity, 5);

    expect(await viewModel.markTaken(), isTrue);
    expect(viewModel.state.medicine?.quantity, 4);
  });

  test('markTaken stops at zero', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm4',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );
    await viewModel.load();

    expect(await viewModel.markTaken(), isFalse);
    expect(viewModel.state.medicine?.quantity, 0);
  });

  test('updateMedicine persists changed cabinet fields', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );
    await viewModel.load();
    final Medicine updated = viewModel.state.medicine!.copyWith(
      name: 'Amoxicillin updated',
      quantity: 12,
    );

    expect(await viewModel.updateMedicine(updated), isTrue);
    expect((await repository.getMedicine('m2'))?.name, 'Amoxicillin updated');
    expect((await repository.getMedicine('m2'))?.quantity, 12);
  });

  test('updateMedicine rejects another medicine id', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );
    await viewModel.load();

    expect(
      await viewModel.updateMedicine(
        viewModel.state.medicine!.copyWith(id: 'm1'),
      ),
      isFalse,
    );
    expect((await repository.getMedicine('m2'))?.name, 'Amoxicillin');
  });

  test('US28 stock addition persists in the cabinet repository', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );
    await viewModel.load();
    final Medicine updated = viewModel.state.medicine!.copyWith(quantity: 26);

    expect(await viewModel.updateMedicine(updated), isTrue);
    expect((await repository.getMedicine('m2'))?.quantity, 26);
    expect(
      (await repository.listMedicines())
          .firstWhere((m) => m.id == 'm2')
          .quantity,
      26,
    );
  });

  test(
    'US12 pause cancels reminders and suppresses missed flags until resume',
    () async {
      final FakeNotificationScheduler scheduler = FakeNotificationScheduler();
      final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
        repository: repository,
        medicineId: 'm2',
        scheduler: scheduler,
        clock: clock,
      );
      await viewModel.load();
      final DateTime resumeAt = DateTime(2026, 11, 25);

      expect(
        await viewModel.setRemindersPaused(true, resumeAt: resumeAt),
        isTrue,
      );

      final Medicine paused = viewModel.state.medicine!;
      expect(paused.remindersPaused, isTrue);
      expect(paused.resumeAt, resumeAt);
      expect(paused.shouldMarkMissedAt(DateTime(2026, 11, 21, 13)), isTrue);
      expect(paused.shouldMarkMissedAt(DateTime(2026, 11, 24, 13)), isFalse);
      expect(paused.shouldMarkMissedAt(DateTime(2026, 11, 25, 13)), isTrue);
      expect(scheduler.schedules['m2'], isNull);
    },
  );

  test('US12 resume schedules only future reminder times', () async {
    final FakeNotificationScheduler scheduler = FakeNotificationScheduler();
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: scheduler,
      clock: clock,
    );
    await viewModel.load();
    final DateTime resumeAt = DateTime(2026, 11, 25);
    await viewModel.setRemindersPaused(true, resumeAt: resumeAt);

    expect(await viewModel.setRemindersPaused(false), isTrue);

    expect(viewModel.state.medicine?.remindersPaused, isFalse);
    expect(viewModel.state.medicine?.resumeAt, isNull);
    expect(scheduler.schedules['m2'], isNotNull);
    expect(
      scheduler.schedules['m2']!.every((date) => date.isAfter(clock.now())),
      isTrue,
    );
  });

  test(
    'US15 updates future reminder times without changing dose history',
    () async {
      final FakeNotificationScheduler scheduler = FakeNotificationScheduler();
      final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
        repository: repository,
        medicineId: 'm2',
        scheduler: scheduler,
        clock: clock,
      );
      await viewModel.load();
      final Medicine original = viewModel.state.medicine!;

      expect(
        await viewModel.updateReminderTimes(<String>[
          '15:00',
          '13:00',
          '15:00',
        ]),
        isTrue,
      );

      expect(viewModel.state.medicine?.reminderTimes, <String>[
        '13:00',
        '15:00',
      ]);
      expect(scheduler.schedules['m2'], isNotNull);
      expect(
        scheduler.schedules['m2']!.every((date) => date.isAfter(clock.now())),
        isTrue,
      );
      expect(viewModel.state.medicine?.takenLast7Days, original.takenLast7Days);
      expect(
        viewModel.state.medicine?.missedLast7Days,
        original.missedLast7Days,
      );

      expect(
        await viewModel.updateReminderTimes(<String>['13:00', '15:00']),
        isTrue,
      );
      expect(scheduler.schedules['m2'], isNotNull);
    },
  );

  test('deleteMedicine removes the record and updates the state', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: repository,
      medicineId: 'm2',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );
    await viewModel.load();

    expect(await viewModel.deleteMedicine(), isTrue);
    expect(viewModel.state.medicine, isNull);
    expect(await repository.getMedicine('m2'), isNull);
  });

  test('load sets hasError when the repository throws', () async {
    final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
      repository: _ThrowingMedicineRepository(),
      medicineId: 'm1',
      scheduler: FakeNotificationScheduler(),
      clock: clock,
    );

    await viewModel.load();

    expect(viewModel.state.hasError, isTrue);
  });
}

class _ThrowingMedicineRepository implements MedicineRepository {
  @override
  Future<List<Medicine>> listMedicines({String? filter}) async =>
      throw StateError('offline');

  @override
  Future<Medicine?> getMedicine(String id) async => throw StateError('offline');

  @override
  Future<void> markTaken(String id) async {}

  @override
  Future<void> addMedicine(Medicine medicine) async {}

  @override
  Future<void> updateMedicine(Medicine medicine) async {}

  @override
  Future<void> deleteMedicine(String id) async {}

  @override
  Stream<List<Medicine>> watchMedicines() => const Stream.empty();
}
