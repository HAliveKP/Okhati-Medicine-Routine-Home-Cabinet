import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_top_bar.dart';

/// Privacy notice shown at first run and in Settings (US60).
///
/// States what is stored locally, what is sent to Firebase, and that only
/// minimal usage data is sent to the AI assistant.
class PrivacyAndDataView extends ConsumerWidget {
  const PrivacyAndDataView({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
              child: AppTopBar(
                title: l10n.privacyAndDataTitle,
                backLabel: l10n.commonBack,
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(
                      firstRun ? AppRoutes.onboarding : AppRoutes.settings,
                    );
                  }
                },
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.privacyAndDataTitle,
                      style: AppTypography.heading,
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.m),
                        child: Text(
                          l10n.privacyNoticeBody,
                          style: AppTypography.body,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    Text(l10n.privacyMinimalData, style: AppTypography.title),
                    const SizedBox(height: AppSpacing.s),
                    Text(l10n.privacyFirstRun, style: AppTypography.body),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () => context.go(
                          firstRun ? AppRoutes.onboarding : AppRoutes.settings,
                        ),
                        child: Text(l10n.commonDone),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
