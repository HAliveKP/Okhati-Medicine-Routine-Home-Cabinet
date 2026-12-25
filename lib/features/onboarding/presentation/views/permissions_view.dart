import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/constants/sizes.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';

class PermissionsView extends ConsumerWidget {
  const PermissionsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxHeight < 720;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.s,
              AppSpacing.pageInset,
              AppSpacing.l,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: compact ? 150 : 190,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      width: compact ? 112 : 140,
                      height: compact ? 112 : 140,
                      decoration: const BoxDecoration(
                        color: AppColors.cream,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications_active_outlined,
                          size: 62, color: AppColors.primary),
                    ),
                    Positioned(
                      right: 22,
                      bottom: 18,
                      child: Icon(Icons.check_circle,
                          color: AppColors.surface, size: 32),
                    ),
                  ]),
                ),
                const SizedBox(height: AppSpacing.l),
                Text(l10n.permissionsTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.headingLarge),
                const SizedBox(height: AppSpacing.s),
                Text(l10n.permissionsSubtitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.body
                        .copyWith(color: AppColors.textSecondary)),
                SizedBox(height: compact ? AppSpacing.m : AppSpacing.l),
                _PermissionTile(
                    icon: Icons.notifications_none,
                    title: l10n.permissionsNotifications,
                    body: l10n.permissionsNotificationsBody),
                const SizedBox(height: AppSpacing.s),
                _PermissionTile(
                    icon: Icons.alarm,
                    title: l10n.permissionsAlarms,
                    body: l10n.permissionsAlarmsBody),
                const SizedBox(height: AppSpacing.s),
                _PermissionTile(
                    icon: Icons.camera_alt_outlined,
                    title: l10n.permissionsCamera,
                    body: l10n.permissionsCameraBody),
                SizedBox(height: compact ? AppSpacing.m : AppSpacing.l),
                AppButton(
                    text: l10n.permissionsAllowContinue,
                    onPressed: () => _allowNotifications(context, ref, l10n)),
                const SizedBox(height: AppSpacing.s),
                AppButton(
                    text: l10n.permissionsNotNow,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _finish(context, ref)),
                const SizedBox(height: AppSpacing.s),
                Text(l10n.permissionsSubtitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.meta
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Future<void> _allowNotifications(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    try {
      final bool granted = await ref
              .read(medicineReminderSyncControllerProvider)
              ?.requestNotificationsPermission() ??
          await ref.read(notificationSchedulerProvider).requestPermissions();
      if (!granted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.permissionsNotificationsDenied)),
        );
      }
    } on Object catch (error) {
      debugPrint('Notification permission request failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.permissionsNotificationsDenied)),
        );
      }
    }
    if (context.mounted) await _finish(context, ref);
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await ref
          .read(sharedPreferencesProvider)
          .setBool('permissions_prompted_$uid', true);
    }
    if (context.mounted) context.go(AppRoutes.today);
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile(
      {required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppSizes.entryCardRadius),
        ),
        child: Row(children: [
          Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                  color: AppColors.primaryTint, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary)),
          const SizedBox(width: AppSpacing.m),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                Text(title, style: AppTypography.title),
                const SizedBox(height: AppSpacing.xs),
                Text(body, style: AppTypography.body),
              ])),
        ]),
      );
}
