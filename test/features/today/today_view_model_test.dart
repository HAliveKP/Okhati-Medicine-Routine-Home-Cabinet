import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/domain/models/medicine.dart';
import 'package:okhati/features/today/data/mock_today_repository.dart';
import 'package:okhati/features/today/domain/models/dose.dart';
import 'package:okhati/features/today/domain/repositories/today_repository.dart';
import 'package:okhati/features/today/presentation/viewmodels/today_view_model.dart';

void main() {
  late FakeClock clock;
  late MockTodayRepository todayRepository;
  late MockMedicineRepository medicineRepository;
  late TodayViewModel viewModel;

  setUp(() {
    clock = FakeClock(DateTime(2026, 11, 22, 10));
    todayRepository = MockTodayRepository(clock);
    medicineRepository = MockMedicineRepository.withSeed(
      clock,
      seedMedicines,
    );
    viewModel = TodayViewModel(
      todayRepository: todayRepository,
      medicineRepository: medicineRepository,
    );
  });

  test('loading after disposal does not update state', () async {
    final pending = Completer<List<Dose>>();
    final model = TodayViewModel(
      todayRepository: _DelayedTodayRepository(clock, pending),
      medicineRepository: medicineRepository,
    );
    final loading = model.load();
    model.dispose();
    pending.complete(<Dose>[]);
    await expectLater(loading, completes);
  });

  test('load exposes doses and cabinet stats', () async {
    await viewModel.load();

    expect(viewModel.state.isLoading, isFalse);
    expect(viewModel.state.hasError, isFalse);
    expect(viewModel.state.doses, hasLength(3));
    expect(viewModel.state.stats.total, 12);
    expect(viewModel.state.stats.good, 8);
    expect(viewModel.state.stats.lowStock, 2);
    expect(viewModel.state.stats.expiring, 1);
    expect(viewModel.state.stats.expired, 1);
  });

  test('markTaken marks the dose and decreases medicine quantity', () async {
    await viewModel.load();

    await viewModel.markTaken('d2');

    final Dose dose = viewModel.state.doses.firstWhere((d) => d.id == 'd2');
    expect(dose.status, DoseStatus.taken);

    final Medicine? medicine = await medicineRepository.getMedicine('m2');
    expect(medicine?.quantity, 5);
  });

  test('markTaken does not decrement twice for an already taken dose',
      () async {
    await viewModel.load();

    await viewModel.markTaken('d1');

    final Medicine? medicine = await medicineRepository.getMedicine('m1');
    expect(medicine?.quantity, 24);
  });

  test('repeated taken action does not decrement stock twice', () async {
    await viewModel.load();

    expect(await viewModel.markTaken('d2'), isTrue);
    expect(await viewModel.markTaken('d2'), isFalse);

    final Medicine? medicine = await medicineRepository.getMedicine('m2');
    expect(medicine?.quantity, 5);
  });

  test('US26 deducts prescribed units once and Undo restores them once',
      () async {
    final Medicine starting = (await medicineRepository.getMedicine('m2'))!;
    await medicineRepository.updateMedicine(starting.copyWith(doseAmount: 2));
    await viewModel.load();

    expect(await viewModel.markTaken('d2'), isTrue);
    expect((await medicineRepository.getMedicine('m2'))?.quantity, 4);
    expect(await viewModel.undoTaken('d2'), isTrue);
    expect((await medicineRepository.getMedicine('m2'))?.quantity, 6);
    expect(await viewModel.undoTaken('d2'), isFalse);
    expect((await medicineRepository.getMedicine('m2'))?.quantity, 6);
    expect(
      viewModel.state.doses.firstWhere((dose) => dose.id == 'd2').status,
      DoseStatus.due,
    );
  });

  test('snooze moves the dose 15 minutes later and keeps it due', () async {
    await viewModel.load();
    final DateTime before =
        viewModel.state.doses.firstWhere((d) => d.id == 'd3').scheduledAt;

    await viewModel.snooze('d3');

    final Dose dose = viewModel.state.doses.firstWhere((d) => d.id == 'd3');
    expect(dose.status, DoseStatus.due);
    expect(dose.scheduledAt, before.add(const Duration(minutes: 15)));
  });

  test('load sets hasError when the repository throws', () async {
    final TodayViewModel failing = TodayViewModel(
      todayRepository: _ThrowingTodayRepository(),
      medicineRepository: medicineRepository,
    );

    await failing.load();

    expect(failing.state.isLoading, isFalse);
    expect(failing.state.hasError, isTrue);
  });
}

class _ThrowingTodayRepository implements TodayRepository {
  @override
  Future<List<Dose>> listDoses() async => throw StateError('offline');

  @override
  Future<bool> markTaken(String doseId, {DateTime? takenAt}) async => false;

  @override
  Future<bool> undoTaken(String doseId) async => false;

  @override
  Future<void> snooze(String doseId, Duration by) async {}
}

class _DelayedTodayRepository extends MockTodayRepository {
  _DelayedTodayRepository(super.clock, this.pending);

  final Completer<List<Dose>> pending;

  @override
  Future<List<Dose>> listDoses() => pending.future;
}

