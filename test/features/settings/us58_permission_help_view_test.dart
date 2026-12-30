import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/router/app_routes.dart';
import 'package:okhati/features/settings/data/permission_help_service.dart';
import 'package:okhati/features/settings/presentation/permission_help_provider.dart';
import 'package:okhati/features/settings/presentation/views/permission_help_view.dart';
import 'package:okhati/features/settings/presentation/views/settings_view.dart';

class _FakePermissionHelpService implements PermissionHelpService {
  bool opened = true;
  int statusChecks = 0;

  @override
  Future<Map<String, bool?>> getStatuses() async {
    statusChecks++;
    return <String, bool?>{
      'notifications': true,
      'exactAlarms': false,
      'battery': null,
    };
  }

  @override
  Future<bool> openSettings(String kind) async => opened;
}

Widget _harness({
  required Locale locale,
  required _FakePermissionHelpService service,
}) {
  final GoRouter router = GoRouter(
    initialLocation: '/settings',
    routes: <RouteBase>[
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsView(),
      ),
      GoRoute(
        path: AppRoutes.permissionHelp,
        builder: (context, state) => const PermissionHelpView(),
      ),
    ],
  );
  return ProviderScope(
    overrides: <Override>[
      permissionHelpServiceProvider.overrideWithValue(service),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      locale: locale,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(1.5),
        ),
        child: child!,
      ),
    ),
  );
}

void main() {
  testWidgets('US58 can be opened from Settings and shows all three steps', (
    tester,
  ) async {
    final _FakePermissionHelpService service = _FakePermissionHelpService();
    await tester
        .pumpWidget(_harness(locale: const Locale('en'), service: service));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Permission help').first);
    await tester.tap(find.text('Permission help').first);
    await tester.pumpAndSettle();

    expect(find.byType(PermissionHelpView), findsOneWidget);
    expect(find.text('1. Allow notifications'), findsOneWidget);
    expect(find.text('2. Allow exact alarms'), findsOneWidget);
    expect(find.text('3. Allow background use'), findsOneWidget);
    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Not allowed'), findsOneWidget);
    expect(find.text("Can't check"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('US58 displays Nepali help without overflow at 150% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _harness(
        locale: const Locale('ne'),
        service: _FakePermissionHelpService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('अनुमतिमा सहायता').first);
    await tester.tap(find.text('अनुमतिमा सहायता').first);
    await tester.pumpAndSettle();

    expect(find.text('१. सूचना खुला गर्नुहोस्'), findsOneWidget);
    expect(find.text('सेटिङ खोल्नुहोस्').first, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('US58 explains manual steps if a settings page cannot open', (
    tester,
  ) async {
    final _FakePermissionHelpService service = _FakePermissionHelpService()
      ..opened = false;
    await tester
        .pumpWidget(_harness(locale: const Locale('en'), service: service));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Permission help').first);
    await tester.tap(find.text('Permission help').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open settings').first);
    await tester.pumpAndSettle();

    expect(find.text('If this page did not open'), findsOneWidget);
    expect(
      find.textContaining('Notifications, App notifications, and Okhati'),
      findsOneWidget,
    );
  });

  testWidgets('US58 refreshes the permission status when the app resumes', (
    tester,
  ) async {
    final _FakePermissionHelpService service = _FakePermissionHelpService();
    await tester
        .pumpWidget(_harness(locale: const Locale('en'), service: service));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Permission help').first);
    await tester.tap(find.text('Permission help').first);
    await tester.pumpAndSettle();
    final int checksBeforeResume = service.statusChecks;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(service.statusChecks, greaterThan(checksBeforeResume));
  });
}
