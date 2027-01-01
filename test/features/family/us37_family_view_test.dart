import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/router/app_routes.dart';
import 'package:okhati/features/family/presentation/profile_providers.dart';
import 'package:okhati/features/family/presentation/views/family_view.dart';

void main() {
  testWidgets('US37 empty family offers join and invite navigation',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/family',
      routes: [
        GoRoute(path: '/family', builder: (_, __) => const FamilyView()),
        GoRoute(
          path: AppRoutes.joinFamily,
          builder: (_, __) => const Scaffold(body: Text('Join destination')),
        ),
        GoRoute(
          path: AppRoutes.invite,
          builder: (_, __) => const Scaffold(body: Text('Invite destination')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          familyMembersProvider.overrideWith((ref) => Stream.value([])),
          familyContextProvider.overrideWith((ref) => Stream.value(null)),
          managedProfilesProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Join a family'), findsOneWidget);
    expect(find.text('Invite family member'), findsOneWidget);
    await tester.tap(find.text('Join a family'));
    await tester.pumpAndSettle();
    expect(find.text('Join destination'), findsOneWidget);
    router.go('/family');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invite family member'));
    await tester.pumpAndSettle();
    expect(find.text('Invite destination'), findsOneWidget);
  });
}
