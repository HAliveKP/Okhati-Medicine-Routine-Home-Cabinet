import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/router/app_routes.dart';
import 'package:okhati/features/settings/domain/repositories/account_deletion_repository.dart';
import 'package:okhati/features/settings/presentation/account_deletion_provider.dart';
import 'package:okhati/features/settings/presentation/views/delete_account_view.dart';
import 'package:okhati/features/settings/presentation/views/settings_view.dart';

class _FakeAccountDeletionRepository implements AccountDeletionRepository {
  _FakeAccountDeletionRepository({this.failure});

  final AccountDeletionFailure? failure;
  int deleteCalls = 0;

  @override
  bool get requiresPasswordReauthentication => false;

  @override
  Future<void> deleteAccount({String? password}) async {
    deleteCalls++;
    final AccountDeletionFailure? error = failure;
    if (error != null) throw AccountDeletionException(error);
  }
}

Widget _harness(
  _FakeAccountDeletionRepository repository, {
  String initialLocation = AppRoutes.deleteAccount,
}) {
  final GoRouter router = GoRouter(
    initialLocation: initialLocation,
    overridePlatformDefaultLocation: true,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.deleteAccount,
        builder: (context, state) => const DeleteAccountView(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const Scaffold(body: Text('Sign in')),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const Scaffold(body: SettingsView()),
      ),
    ],
  );
  return ProviderScope(
    overrides: <Override>[
      accountDeletionRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

Future<void> _confirmAndDelete(WidgetTester tester) async {
  await tester.tap(find.text('I understand this cannot be undone.'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Delete account').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Permanently delete'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'Given settings, when opening account deletion, then the flow opens',
      (tester) async {
    final _FakeAccountDeletionRepository repository =
        _FakeAccountDeletionRepository();
    await tester.pumpWidget(
      _harness(repository, initialLocation: AppRoutes.settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delete account'), findsOneWidget);
    await tester.ensureVisible(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    expect(find.byType(DeleteAccountView), findsOneWidget);
    expect(repository.deleteCalls, 0);
  });

  testWidgets(
      'Given acknowledgement, when confirming twice, then the account is deleted',
      (
    tester,
  ) async {
    final _FakeAccountDeletionRepository repository =
        _FakeAccountDeletionRepository();
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(repository.deleteCalls, 0);
    await tester.tap(find.text('I understand this cannot be undone.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    expect(repository.deleteCalls, 0);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Are you absolutely sure?'), findsOneWidget);
    expect(repository.deleteCalls, 0);
    await tester.tap(find.text('Permanently delete'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows the ownership transfer block without deleting data', (
    tester,
  ) async {
    final _FakeAccountDeletionRepository repository =
        _FakeAccountDeletionRepository(
      failure: AccountDeletionFailure.transferFamilyOwnership,
    );
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await _confirmAndDelete(tester);

    expect(repository.deleteCalls, 1);
    expect(
      find.text('Transfer family ownership before deleting your account.'),
      findsOneWidget,
    );
  });

  testWidgets('cancelling the final confirmation preserves the account', (
    tester,
  ) async {
    final _FakeAccountDeletionRepository repository =
        _FakeAccountDeletionRepository();
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I understand this cannot be undone.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 0);
    expect(find.text('This action is permanent'), findsOneWidget);
  });
}
