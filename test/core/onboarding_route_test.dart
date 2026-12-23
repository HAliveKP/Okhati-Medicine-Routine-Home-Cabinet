import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/router/app_routes.dart';
import 'package:okhati/core/router/app_router.dart';

void main() {
  test('Given first launch, when signed out, then onboarding remains available',
      () {
    expect(
        AppRouter.resolveRedirect(
            path: AppRoutes.splash,
            signedIn: false,
            onboardingSeen: false,
            uid: null,
            permissionsPrompted: (_) => false),
        isNull);
  });

  test(
      'Given completed onboarding, when signed out on relaunch, then sign in opens',
      () {
    expect(
        AppRouter.resolveRedirect(
            path: AppRoutes.splash,
            signedIn: false,
            onboardingSeen: true,
            uid: null,
            permissionsPrompted: (_) => false),
        AppRoutes.signIn);
  });

  test(
      'Given a new signed-in user, when routing to Today, then permissions appear once',
      () {
    expect(
        AppRouter.resolveRedirect(
            path: AppRoutes.today,
            signedIn: true,
            onboardingSeen: true,
            uid: 'user-1',
            permissionsPrompted: (_) => false),
        AppRoutes.permissions);
  });

  test(
      'Given permissions were handled, when signing in again, then Today opens',
      () {
    expect(
        AppRouter.resolveRedirect(
            path: AppRoutes.signIn,
            signedIn: true,
            onboardingSeen: true,
            uid: 'user-1',
            permissionsPrompted: (_) => true),
        AppRoutes.today);
  });
}
