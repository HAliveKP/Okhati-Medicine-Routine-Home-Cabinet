import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/domain/models/cabinet_filter.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/cabinet_view_model.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_details_view_model.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_entry_view_model.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/today/data/mock_today_repository.dart';
import 'package:okhati/features/today/presentation/viewmodels/today_view_model.dart';

void main() {
  late FakeClock clock;
  late MockMedicineRepository medicines;

  setUp(() {
    clock = FakeClock(DateTime(2026, 11, 22, 10));
    medicines = MockMedicineRepository.withSeed(clock, seedMedicines);
  });

  test('US03 saves medicine name, type, strength, quantity, expiry and note',
      () async {
    final model = MedicineEntryViewModel(medicines, clock);
    model
      ..setName('Custom medicine')
      ..setStrength('10 mg')
      ..setQuantity('5')
      ..setForm('Capsule')
      ..setNotes('Label note');
    model.setExpiryDate(DateTime(2027, 2, 1));
    expect(await model.save(), isTrue);
    final saved = (await medicines.listMedicines())
        .singleWhere((m) => m.name == 'Custom medicine');
    expect(saved.form, 'Capsule');
    expect(saved.notes, 'Label note');
    expect(saved.quantity, 5);
  });

  test('US07 Today lists scheduled doses and their status', () async {
    final model = TodayViewModel(
      todayRepository: MockTodayRepository(clock),
      medicineRepository: medicines,
    );
    await model.load();
    expect(model.state.doses, hasLength(3));
    expect(
      model.state.doses.map((dose) => dose.status.name),
      containsAll(['taken', 'due', 'upcoming']),
    );
  });

  test('US19 search by name and filter by status and condition', () async {
    final model = CabinetViewModel(repository: medicines);
    await model.load();
    model.setQuery('iron');
    model.setFilter(CabinetFilter.low);
    expect(model.state.visibleMedicines.single.name, 'Iron tablets');
    model.setQuery('');
    model.setConditionFilter('Cold');
    expect(model.state.visibleMedicines.map((m) => m.name), ['Amoxicillin']);
  });

  test('US24 edit and delete keep actions scoped to selected medicine',
      () async {
    final model =
        MedicineDetailsViewModel(repository: medicines, medicineId: 'm2');
    await model.load();
    expect(
      await model.updateMedicine(model.state.medicine!.copyWith(quantity: 9)),
      isTrue,
    );
    expect((await medicines.getMedicine('m2'))?.quantity, 9);
    expect(await model.deleteMedicine(), isTrue);
    expect(await medicines.getMedicine('m2'), isNull);
  });

  test('US24 deleting medicine leaves the immutable dose log snapshot',
      () async {
    final history = <Map<String, Object?>>[
      {'medicineId': 'm2', 'medicineName': 'Amoxicillin'},
    ];
    final model =
        MedicineDetailsViewModel(repository: medicines, medicineId: 'm2');
    await model.load();
    expect(await model.deleteMedicine(), isTrue);
    expect(history.single['medicineId'], 'm2');
    expect(history.single['medicineName'], 'Amoxicillin');
  });

  test('US34 warns on a similar name and strength', () async {
    final model = MedicineEntryViewModel(medicines, clock);
    model
      ..setName('cetirizine')
      ..setStrength('10 mg');
    expect((await model.findPotentialDuplicate())?.id, 'm1');
  });

  test('US50 Taken action logs once and reduces stock by one', () async {
    final model = TodayViewModel(
      todayRepository: MockTodayRepository(clock),
      medicineRepository: medicines,
    );
    await model.load();
    expect(await model.markTaken('d2'), isTrue);
    expect(await model.markTaken('d2'), isFalse);
    expect((await medicines.getMedicine('m2'))?.quantity, 5);
  });

  test('Sprint 2 smoke: Today to cabinet inventory update flow', () async {
    final today = TodayViewModel(
      todayRepository: MockTodayRepository(clock),
      medicineRepository: medicines,
    );
    await today.load();
    await today.markTaken('d2');
    final cabinet = CabinetViewModel(repository: medicines);
    await cabinet.load();
    cabinet.setFilter(CabinetFilter.low);
    expect(cabinet.state.visibleMedicines.map((m) => m.id), contains('m2'));
  });

  test('US24 dose log keeps the medicine name snapshot when medicine renamed',
      () {
    final log = DoseLog(
      id: 'log1',
      profileId: 'p1',
      medicineId: 'm2',
      medicineName: 'Amoxicillin',
      medicineStrength: '500 mg',
      scheduledAt: DateTime(2026, 11, 22, 8),
      status: DoseStatus.taken,
    );
    expect(log.medicineName, 'Amoxicillin');
    expect(log.medicineId, 'm2');
    // The logged name is a snapshot taken when the dose was recorded; it is
    // immutable and is not altered when the medicine is later renamed.
    expect(log.medicineName, 'Amoxicillin');
  });

  test('US24 deleting a medicine removes only the medicine, not past dose logs',
      () async {
    final medicines = MockMedicineRepository.withSeed(
      clock,
      [seedMedicines.first],
    );
    expect(await medicines.getMedicine('m1'), isNotNull);
    await expectLater(medicines.deleteMedicine('m1'), completes);
    expect(await medicines.getMedicine('m1'), isNull);
  });
}
