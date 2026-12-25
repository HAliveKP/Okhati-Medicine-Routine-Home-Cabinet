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
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(children: [
                CircleAvatar(
                    backgroundColor: AppColors.amber,
                    child: Text(name.isEmpty ? '?' : name[0].toUpperCase())),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(name.isEmpty ? l10n.moreTitle : name,
                          style: AppTypography.title
                              .copyWith(color: AppColors.surface)),
                      Text(l10n.settingsSignedIn,
                          style: AppTypography.body
                              .copyWith(color: AppColors.primaryTint)),
                    ])),
              ]),
            ),
            const SizedBox(height: AppSpacing.m),
            _MoreLink(
                label: l10n.moreSettings,
                onTap: () => context.go(AppRoutes.settings)),
            _MoreLink(
                label: l10n.reminderHelpTitle,
                onTap: () => context.go(AppRoutes.reminderHelp)),
            _MoreLink(
                label: l10n.morePrivacyAndData,
                onTap: () => context.go(AppRoutes.privacyAndData)),
            const SizedBox(height: AppSpacing.l),
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.coralTint,
                    foregroundColor: AppColors.coralDark),
                onPressed: () => _confirmSignOut(context, ref, l10n),
                child: Text(l10n.settingsLogOut),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageInset),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(l10n.settingsLogOutConfirmTitle, style: AppTypography.heading),
            const SizedBox(height: AppSpacing.s),
            Text(l10n.settingsLogOutConfirmBody,
                textAlign: TextAlign.center, style: AppTypography.body),
            const SizedBox(height: AppSpacing.l),
            SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    child: Text(l10n.settingsLogOut))),
            TextButton(
                onPressed: () => Navigator.pop(sheetContext, false),
                child: Text(l10n.commonCancel)),
          ]),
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
  const _MoreLink({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
            title: Text(label),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap),
      );
}
