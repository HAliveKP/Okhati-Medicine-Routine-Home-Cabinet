import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/router/app_routes.dart';
import '../viewmodels/onboarding_view_model.dart';
import '../widgets/onboarding_screen.dart';

class OnboardingView extends ConsumerWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OnboardingState state = ref.watch(onboardingViewModelProvider);
    final int step = state.step.clamp(0, 1);
    final OnboardingViewModel model = ref.read(
      onboardingViewModelProvider.notifier,
    );
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<String> titles = <String>[
      l10n.onboarding1Title,
      l10n.onboarding2Title,
    ];
    final List<String> bodies = <String>[
      l10n.onboarding1Body,
      l10n.onboarding2Body,
    ];
    final List<String> illustrations = <String>[
      'assets/illustrations/onboarding_dose.png',
      'assets/illustrations/onboarding_family.png',
    ];
    Future<void> finish() async {
      await ref
          .read(sharedPreferencesProvider)
          .setBool('onboarding_seen', true);
      model.reset();
      if (context.mounted) context.go(AppRoutes.signIn);
    }

    final Locale selected = ref.watch(localeProvider);
    final AppSettingsController settings =
        ref.read(appSettingsControllerProvider);

    return OnboardingScreen(
      step: state.step,
      title: titles[state.step],
      body: bodies[state.step],
      illustrationPath: illustrations[state.step],
      locale: selected,
      onLocaleChanged: settings.setLocale,
      showPrivacy: step == 1,
      privacyLabel: l10n.morePrivacyAndData,
      onPrivacy: () => context.push(AppRoutes.privacyAndData),
      skipLabel: l10n.commonSkip,
      nextLabel: step == 1 ? l10n.onboardingGetStarted : l10n.commonNext,
      onSkip: finish,
      onNext: step == 1 ? finish : model.next,
      onPrevious: model.reset,
    );
  }
}
