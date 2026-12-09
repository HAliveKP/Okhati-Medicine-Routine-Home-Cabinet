import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/features/auth/data/mock_authentication_repository.dart';
import 'package:okhati/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/today/data/mock_today_repository.dart';
import 'package:okhati/features/today/presentation/viewmodels/today_view_model.dart';
import '../../helpers/fake_clock.dart';

void main() {
  test('US01 email registration and sign-in validate credentials', () async {
    final repository = MockAuthenticationRepository();
    final model = AuthViewModel(repository);
    model
      ..setName('Shreeza')
      ..setEmail('person@example.com')
      ..setPassword('valid-pass-123');
    expect(await model.submit(createAccount: true), isTrue);
    expect(await model.submit(createAccount: false), isTrue);
    expect(await model.signInWithGoogle(), isTrue);
  });

  test(
      'US02 language choice exposes English and Nepali and can change in settings',
      () {
    expect(AppLocalizations.supportedLocales, contains(const Locale('en')));
    expect(AppLocalizations.supportedLocales, contains(const Locale('ne')));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appSettingsControllerProvider).setLocale(const Locale('ne'));
    expect(container.read(localeProvider).languageCode, 'ne');
    container.read(appSettingsControllerProvider).setLocale(const Locale('en'));
    expect(container.read(localeProvider).languageCode, 'en');
  });

  test('Sprint 1 smoke: app services use deterministic clock and mock account',
      () async {
    final clock = TestClock(DateTime(2026, 11, 22, 10));
    final medicines = MockMedicineRepository.withSeed(clock, seedMedicines);
    final today = TodayViewModel(
      todayRepository: MockTodayRepository(clock),
      medicineRepository: medicines,
    );
    await today.load();
    expect(today.state.doses, hasLength(3));
    expect(clock.now(), DateTime(2026, 11, 22, 10));
  });
}
