import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_entry_view_model.dart';

void main() {
  late MockMedicineRepository repository;
  late MedicineEntryViewModel viewModel;

  setUp(() {
    const clock = RealClock();
    repository = MockMedicineRepository.withSeed(clock, seedMedicines);
    viewModel = MedicineEntryViewModel(repository, clock);
  });

  test('editing persists medicine fields and keeps the original record id',
      () async {
    await viewModel.loadForEdit('m2');
    viewModel
      ..setName('Amoxicillin course')
      ..setStrength('500 mg')
      ..setQuantity('9')
      ..setForm('Capsule')
      ..setDoseInstruction('1 capsule with water')
      ..setAlertAt('4')
      ..setNotes('Keep refrigerated');
    viewModel.setExpiryDate(DateTime(2027, 2, 1));

    expect(await viewModel.save(), isTrue);

    final medicine = await repository.getMedicine('m2');
    expect(medicine?.id, 'm2');
    expect(medicine?.name, 'Amoxicillin course');
    expect(medicine?.quantity, 9);
    expect(medicine?.form, 'Capsule');
    expect(medicine?.doseInstruction, '1 capsule with water');
    expect(medicine?.alertAt, 4);
    expect(medicine?.notes, 'Keep refrigerated');
  });

  test('editing does not flag the same medicine as a duplicate', () async {
    await viewModel.loadForEdit('m2');

    expect(await viewModel.findPotentialDuplicate(), isNull);
  });

  test('editing other fields preserves the attached medicine photo', () async {
    final original = (await repository.getMedicine('m2'))!;
    await repository.updateMedicine(
      original.copyWith(imageUrl: 'https://example.test/medicine.jpg'),
    );
    await viewModel.loadForEdit('m2');
    viewModel.setName('Amoxicillin updated');

    expect(await viewModel.save(), isTrue);
    expect(
      (await repository.getMedicine('m2'))?.imageUrl,
      'https://example.test/medicine.jpg',
    );
  });

  test('invalid alert quantity is rejected', () async {
    await viewModel.loadForEdit('m2');
    viewModel.setAlertAt('-1');

    expect(await viewModel.save(), isFalse);
    expect(viewModel.state.error, isTrue);
  });
}
