import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/viewmodels/auth_view_model.dart';
import '../../../history/presentation/viewmodels/history_view_model.dart';
import '../../../history/presentation/history_provider.dart';
import '../../../today/presentation/viewmodels/today_view_model.dart';

class MoreView extends ConsumerWidget {
  const MoreView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = ref.watch(profileNameProvider);
    final email = ref.watch(authUserProvider).valueOrNull?.email ?? '';
    final locale = ref.watch(localeProvider);
    final settings = ref.read(appSettingsControllerProvider);
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pageInset),
          children: [
            Text(l10n.moreTitle, style: AppTypography.headingLarge),
            const SizedBox(height: AppSpacing.l),
            Container(
              padding: const EdgeInsets.all(AppSpacing.l),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primaryTint,
                    child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
                  ),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? l10n.moreTitle : name,
                          style: AppTypography.title,
                        ),
                        Text(
                          email.isEmpty ? l10n.settingsSignedIn : email,
                          style: AppTypography.body,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            _MoreLink(
              icon: Icons.history,
              label: l10n.moreHistory,
              subtitle: l10n.moreHistoryDescription,
              onTap: () => context.push(AppRoutes.history),
            ),
            _MoreLink(
              icon: Icons.chat_bubble_outline,
              label: l10n.moreMediGuide,
              subtitle: l10n.moreMediGuideDescription,
              onTap: () => context.push(AppRoutes.mediGuide),
            ),
            _MoreLink(
              icon: Icons.notifications_outlined,
              label: l10n.moreNotificationSettings,
              subtitle: l10n.moreNotificationDescription,
              onTap: () => context.push(AppRoutes.notificationSettings),
            ),
            _MoreLink(
              icon: Icons.tune,
              label: l10n.moreSettings,
              subtitle: l10n.moreSettingsDescription,
              onTap: () => context.push(AppRoutes.settings),
            ),
            _MoreLink(
              icon: Icons.shield_outlined,
              label: l10n.morePrivacyAndData,
              subtitle: l10n.morePrivacyDescription,
              onTap: () => context.push(AppRoutes.privacyAndData),
            ),
            _MoreLink(
              icon: Icons.language,
              label: l10n.moreLanguage,
              onTap: settings.toggleLocale,
              subtitle: locale.languageCode == 'ne'
                  ? l10n.moreNepali
                  : l10n.moreEnglish,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.moreVersion,
              textAlign: TextAlign.center,
              style: AppTypography.meta,
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> confirmSignOut(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.settingsLogOutConfirmTitle,
                style: AppTypography.heading,
              ),
              const SizedBox(height: AppSpacing.s),
              Text(
                l10n.settingsLogOutConfirmBody,
                textAlign: TextAlign.center,
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.l),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: Text(l10n.settingsLogOut),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext, false),
                child: Text(l10n.commonCancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(medicineReminderSyncControllerProvider)?.stopAndClear();
    await ref.read(notificationSchedulerProvider).cancelAll();
    ref.invalidate(todayViewModelProvider);
    ref.invalidate(historyViewModelProvider);
    ref.invalidate(medicineRepositoryProvider);
    ref.invalidate(todayRepositoryProvider);
    ref.invalidate(historyRepositoryProvider);
    await ref.read(authRepositoryProvider).signOut();
    if (context.mounted) context.go(AppRoutes.signIn);
  }
}

class _MoreLink extends StatelessWidget {
  const _MoreLink({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryTint,
              child: Icon(icon, color: AppColors.primary),
            ),
            title: Text(label, style: AppTypography.title),
            subtitle: subtitle == null
                ? null
                : Text(subtitle!, style: AppTypography.body),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary,
            ),
            onTap: onTap,
          ),
        ),
      );
}
