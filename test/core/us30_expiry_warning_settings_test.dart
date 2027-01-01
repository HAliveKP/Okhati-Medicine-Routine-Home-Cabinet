import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/settings/data/shared_preferences_app_preferences_repository.dart';
import 'package:okhati/core/settings/domain/app_preferences.dart';
import 'package:okhati/features/medicine/domain/models/medicine_status.dart';

void main() {
  test('US30 defaults to 30 and persists only supported warning windows',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = SharedPreferencesAppPreferencesRepository(preferences);
    expect((await repository.load()).expiryWarningDays, 30);
    final container = ProviderContainer(
      overrides: [
        appPreferencesRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final settings = container.read(appSettingsControllerProvider);
    settings.setExpiryWarningDays(14);
    expect(container.read(expiryWarningDaysProvider), 14);
    await Future<void>.delayed(Duration.zero);
    expect((await repository.load()).expiryWarningDays, 14);
    settings.setExpiryWarningDays(12);
    expect(container.read(expiryWarningDaysProvider), 14);
    expect(AppPreferences.expiryWarningOptions, [7, 14, 30, 60]);
  });

  test('US30 recalculates status when the warning window changes', () {
    final now = DateTime(2026, 5, 1);
    MedicineStatus status(int days) => statusFor(
          quantity: 20,
          expiryDate: DateTime(2026, 5, 21),
          now: now,
          warningDays: days,
        );
    expect(status(14), MedicineStatus.good);
    expect(status(30), MedicineStatus.expiring);
  });
}
