import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:okhati/features/onboarding/presentation/widgets/onboarding_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding buttons advance, switch language, and open privacy',
      (tester) async {
    int step = 0;
    bool finished = false;
    bool privacyOpened = false;
    Locale locale = const Locale('en');

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return OnboardingScreen(
              step: step,
              title: step == 0 ? 'Never miss a dose' : 'Care together',
              body: 'A medication routine for your family.',
              illustrationPath: 'assets/illustrations/onboarding_dose.png',
              locale: locale,
              onLocaleChanged: (value) => setState(() => locale = value),
              showPrivacy: step == 1,
              privacyLabel: 'Privacy and data',
              onPrivacy: () => setState(() => privacyOpened = true),
              skipLabel: 'Skip',
              nextLabel: step == 0 ? 'Next' : 'Get started',
              onSkip: () => setState(() => finished = true),
              onNext: () => setState(() {
                if (step == 0) {
                  step = 1;
                } else {
                  finished = true;
                }
              }),
            );
          },
        ),
      ),
    );

    expect(find.text('Never miss a dose'), findsOneWidget);
    await tester.tap(find.text('नेपाली'));
    await tester.pumpAndSettle();
    expect(locale.languageCode, 'ne');
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(locale.languageCode, 'en');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Care together'), findsOneWidget);
    await tester.tap(find.text('Privacy and data'));
    await tester.pumpAndSettle();
    expect(privacyOpened, isTrue);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
  });

  testWidgets('skip invokes the onboarding completion callback',
      (tester) async {
    bool skipped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          step: 0,
          title: 'Never miss a dose',
          body: 'A medication routine for your family.',
          illustrationPath: 'assets/illustrations/onboarding_dose.png',
          locale: const Locale('en'),
          onLocaleChanged: (_) {},
          showPrivacy: false,
          privacyLabel: 'Privacy and data',
          onPrivacy: () {},
          skipLabel: 'Skip',
          nextLabel: 'Next',
          onSkip: () => skipped = true,
          onNext: () {},
        ),
      ),
    );
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(skipped, isTrue);
  });
}
