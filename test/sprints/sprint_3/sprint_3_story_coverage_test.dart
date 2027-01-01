import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/domain/models/cabinet_filter.dart';
import 'package:okhati/features/medicine/domain/models/medicine_status.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/cabinet_view_model.dart';

void main() {
  late FakeClock clock;
  late MockMedicineRepository medicines;
  late CabinetViewModel cabinet;

  setUp(() {
    clock = FakeClock(DateTime(2026, 11, 22, 10));
    medicines = MockMedicineRepository.withSeed(clock, seedMedicines);
    cabinet = CabinetViewModel(repository: medicines);
  });

  test('US09 condition tags are saved and shown from medicine metadata',
      () async {
    final medicine = (await medicines.getMedicine('m2'))!;
    await medicines.updateMedicine(
      medicine.copyWith(
        conditionTag: 'Cold',
        conditionTags: const ['Cold', 'Allergy'],
      ),
    );
    expect(
      (await medicines.getMedicine('m2'))!.allConditionTags,
      ['Cold', 'Allergy'],
    );
  });

  test('US31 Low Expiring and Expired filters find each status group',
      () async {
    await cabinet.load();
    cabinet.setFilter(CabinetFilter.problems);
    expect(
      cabinet.state.visibleMedicines.map((m) => m.status),
      containsAll([
        MedicineStatus.lowStock,
        MedicineStatus.expiring,
        MedicineStatus.expired,
      ]),
    );
  });

  test('US32 condition filter shows only matching tagged medicines', () async {
    await cabinet.load();
    cabinet.setConditionFilter('Diabetes');
    expect(cabinet.state.visibleMedicines.map((m) => m.name), ['Metformin']);
  });

  test('US33 photo metadata survives medicine repository updates', () async {
    final medicine = (await medicines.getMedicine('m2'))!;
    await medicines
        .updateMedicine(medicine.copyWith(imageUrl: 'mock://medicine/m2.jpg'));
    expect(
      (await medicines.getMedicine('m2'))?.imageUrl,
      'mock://medicine/m2.jpg',
    );
  });

  test('US49 app settings support large text and high contrast', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final settings = container.read(appSettingsControllerProvider);
    settings.setLargeText(true);
    settings.setHighContrast(true);
    expect(container.read(textScaleProvider), 1.25);
    expect(container.read(highContrastProvider), isTrue);
  });

  test('US51 medicine cards can read saved photo metadata', () async {
    final medicine = (await medicines.getMedicine('m1'))!;
    await medicines
        .updateMedicine(medicine.copyWith(imageUrl: 'mock://medicine/m1.jpg'));
    expect(
      (await medicines.getMedicine('m1'))?.imageUrl,
      'mock://medicine/m1.jpg',
    );
  });

  test('Sprint 3 smoke: filter cabinet by condition then status', () async {
    await cabinet.load();
    cabinet.setConditionFilter('Cold');
    cabinet.setFilter(CabinetFilter.low);
    expect(cabinet.state.visibleMedicines.map((m) => m.name), ['Amoxicillin']);
    expect(clock.now(), DateTime(2026, 11, 22, 10));
  });
}
