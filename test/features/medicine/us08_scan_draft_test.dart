import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/domain/medicine_package_parser.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_entry_view_model.dart';

void main() {
  test('US08 keeps scanned fields editable and saves only after confirmation',
      () async {
    const clock = RealClock();
    final repository = MockMedicineRepository.withSeed(clock, seedMedicines);
    final model = MedicineEntryViewModel(repository, clock);
    final before = (await repository.listMedicines()).length;
    model.applyScanDraft(
      MedicinePackageDraft(
        name: 'US08 sample',
        strength: '500 mg',
        form: 'Tablet',
        quantity: '20',
        expiry: DateTime(2029, 2, 28),
      ),
    );
    expect((await repository.listMedicines()).length, before);
    model.setQuantity('12');
    expect(await model.save(), isTrue);
    final saved = (await repository.listMedicines()).firstWhere(
      (medicine) => medicine.name == 'US08 sample',
    );
    expect(saved.quantity, 12);
    expect(saved.form, 'Tablet');
    expect((await repository.listMedicines()).length, before + 1);
  });

  test('US08 rejects incomplete drafts without saving', () async {
    const clock = RealClock();
    final repository = MockMedicineRepository.withSeed(clock, seedMedicines);
    final model = MedicineEntryViewModel(repository, clock);
    final before = (await repository.listMedicines()).length;
    model.applyScanDraft(const MedicinePackageDraft(name: 'Unclear'));
    expect(await model.save(), isFalse);
    expect((await repository.listMedicines()).length, before);
  });
}
