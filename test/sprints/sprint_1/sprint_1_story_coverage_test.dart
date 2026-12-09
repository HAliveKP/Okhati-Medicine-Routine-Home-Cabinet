import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/router/app_routes.dart';
import 'package:okhati/core/widgets/app_bottom_nav.dart';
import 'package:okhati/features/auth/data/mock_authentication_repository.dart';
import 'package:okhati/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/today/data/mock_today_repository.dart';
import 'package:okhati/features/today/presentation/viewmodels/today_view_model.dart';
import 'package:okhati/features/settings/presentation/views/privacy_and_data_view.dart';
import '../../helpers/fake_clock.dart';
import '../../helpers/pump_widget.dart';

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

  testWidgets('US56 navigation presents exactly four tabs', (tester) async {
    var selectedTab = -1;
    await pumpWidgetWithL10n(
      tester,
      AppBottomNav(
        currentIndex: 0,
        onTabTapped: (index) => selectedTab = index,
      ),
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Cabinet'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.byType(InkWell), findsNWidgets(4));
    await tester.tap(find.text('Family'));
    expect(selectedTab, 2);
  });

  for (final locale in <Locale>[const Locale('en'), const Locale('ne')]) {
    testWidgets(
      'US60 privacy notice is in first-run flow (${locale.languageCode})',
      (tester) async {
        final router = GoRouter(
          initialLocation: AppRoutes.privacyFirstRun,
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.privacyFirstRun,
              builder: (context, state) =>
                  const PrivacyAndDataView(firstRun: true),
            ),
            GoRoute(
              path: AppRoutes.onboarding,
              builder: (context, state) =>
                  const Scaffold(body: Text('Onboarding destination')),
            ),
            GoRoute(
              path: AppRoutes.language,
              builder: (context, state) =>
                  const Scaffold(body: Text('Language destination')),
            ),
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) =>
                  const Scaffold(body: Text('Settings destination')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              locale: locale,
              routerConfig: router,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(PrivacyAndDataView), findsOneWidget);
        expect(find.byType(OutlinedButton), findsOneWidget);
        await tester.tap(find.byType(OutlinedButton));
        await tester.pumpAndSettle();
        expect(find.text('Onboarding destination'), findsOneWidget);
      },
    );
  }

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
