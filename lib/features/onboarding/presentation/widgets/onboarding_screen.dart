import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';

/// The two introductory pages follow the refreshed Figma composition: a tall,
/// colored hero above a cream copy and action area.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({
    super.key,
    required this.step,
    required this.title,
    required this.body,
    required this.illustrationPath,
    required this.locale,
    required this.onLocaleChanged,
    required this.showPrivacy,
    required this.privacyLabel,
    required this.onPrivacy,
    required this.skipLabel,
    required this.nextLabel,
    required this.onSkip,
    required this.onNext,
  });

  final int step;
  final String title;
  final String body;
  final String illustrationPath;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final bool showPrivacy;
  final String privacyLabel;
  final VoidCallback onPrivacy;
  final String skipLabel;
  final String nextLabel;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final double heroHeight = (size.height * .53).clamp(140.0, 510.0);
    final double artworkSize = (size.width - 72)
        .clamp(100.0, 340.0)
        .clamp(0.0, heroHeight - 32);
    final List<Color> heroColors = step == 0
        ? const <Color>[AppColors.gradientStart, AppColors.gradientEnd]
        : const <Color>[AppColors.amber, AppColors.coral];

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            SizedBox(
              height: heroHeight,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: heroColors,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(40),
                  ),
                ),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      top: 12,
                      right: 16,
                      child: _LanguagePill(
                        locale: locale,
                        onLocaleChanged: onLocaleChanged,
                      ),
                    ),
                    Center(
                      child: Container(
                        width: artworkSize,
                        height: artworkSize,
                        margin: const EdgeInsets.only(top: 28),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.cream,
                        ),
                        clipBehavior: Clip.antiAlias,
                        padding: const EdgeInsets.all(14),
                        child: Image.asset(
                          illustrationPath,
                          fit: BoxFit.contain,
                          semanticLabel: title,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Column(
                  children: <Widget>[
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.headingLarge.copyWith(
                        color: const Color(0xFF153F36),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      body,
                      textAlign: TextAlign.center,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _OnboardingPageIndicator(step: step),
                    const Spacer(),
                    AppButton(text: nextLabel, onPressed: onNext),
                    if (showPrivacy)
                      TextButton(
                        onPressed: onPrivacy,
                        child: Text(privacyLabel),
                      )
                    else
                      TextButton(onPressed: onSkip, child: Text(skipLabel)),
                  ],
                ),
                  )),
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill({required this.locale, required this.onLocaleChanged});

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _LanguageChoice(
              label: 'EN',
              selected: locale.languageCode == 'en',
              onTap: () => onLocaleChanged(const Locale('en')),
            ),
            _LanguageChoice(
              label: 'नेपाली',
              selected: locale.languageCode == 'ne',
              onTap: () => onLocaleChanged(const Locale('ne')),
            ),
          ],
        ),
      );
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 50, minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: AppTypography.meta.copyWith(
              color: selected ? AppColors.surface : AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

class _OnboardingPageIndicator extends StatelessWidget {
  const _OnboardingPageIndicator({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(
          2,
          (index) => AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: index == step ? 24 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: index == step ? AppColors.primary : AppColors.line,
              borderRadius: BorderRadius.circular(AppSizes.onboardingDotRadius),
            ),
          ),
        ),
      );
}
