import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.gradientEnd, AppColors.gradientStart],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              children: [
                const Spacer(flex: 3),
                Container(
                  width: 190,
                  height: 190,
                  padding: const EdgeInsets.all(32),
                  decoration: const BoxDecoration(
                    color: Color(0x33FFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.medication_outlined,
                      color: AppColors.primary,
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.l),
                Text(
                  l10n.appTitle,
                  style: AppTypography.display
                      .copyWith(color: AppColors.surface, fontSize: 40),
                ),
                const SizedBox(height: AppSpacing.m),
                Text(
                  l10n.splashBrandNepali,
                  style: AppTypography.heading.copyWith(
                    color: AppColors.primaryTint,
                  ),
                ),
                const SizedBox(height: AppSpacing.l),
                Text(
                  l10n.splashTagline,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.primaryTint,
                  ),
                ),
                const Spacer(flex: 4),
                AppButton(
                  text: l10n.onboardingGetStarted,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.go(AppRoutes.onboarding),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
