import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/app.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps the OkhatiApp so widget tests run within Material/Riverpod scope.
Future<void> pumpApp(WidgetTester tester, {Widget? child}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        authUserProvider.overrideWith((ref) => Stream.value(null)),
        appRouterProvider.overrideWith((ref) {
          final router = AppRouter.create(isSignedIn: () => false);
          ref.onDispose(router.dispose);
          return router;
        }),
      ],
      child: child ?? const OkhatiApp(),
    ),
  );
}
