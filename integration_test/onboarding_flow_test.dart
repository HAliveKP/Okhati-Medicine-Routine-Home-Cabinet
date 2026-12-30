import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:okhati/core/theme/app_colors.dart';
import 'package:okhati/features/onboarding/presentation/widgets/onboarding_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding advances across both refreshed pages',
      (tester) async {
    var step = 0;
    var finished = false;

    Future<void> showPage() async {
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            step: step,
            title: step == 0 ? 'Never miss a dose' : 'Care together',
            body: 'A medication routine for your family.',
            illustrationPath: 'assets/illustrations/onboarding_dose.png',
            locale: const Locale('en'),
            onLocaleChanged: (_) {},
            showPrivacy: step == 1,
            privacyLabel: 'Privacy and data',
            onPrivacy: () {},
            skipLabel: 'Skip',
            nextLabel: step == 0 ? 'Next' : 'Get started',
            onSkip: () => finished = true,
            onNext: () {
              if (step == 0) {
                step = 1;
              } else {
                finished = true;
              }
            },
          ),
        ),
      );
    }

    await showPage();
    expect(find.text('Never miss a dose'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await showPage();
    expect(find.text('Care together'), findsOneWidget);
    expect(find.text('Privacy and data'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(finished, isTrue);
    expect(AppColors.cream, isNotNull);
  });
}
