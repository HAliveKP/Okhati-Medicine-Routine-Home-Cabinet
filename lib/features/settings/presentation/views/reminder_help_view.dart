import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_top_bar.dart';

class ReminderHelpView extends ConsumerWidget {
  const ReminderHelpView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
              child: AppTopBar(
                title: l10n.reminderHelpTitle,
                backLabel: l10n.commonBack,
                onBack: () => context.go(AppRoutes.settings),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                children: [
                  Text(
                    l10n.reminderHelpNotifications,
                    style: AppTypography.title,
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    l10n.reminderHelpNotificationsBody,
                    style: AppTypography.body,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  Text(l10n.reminderHelpExact, style: AppTypography.title),
                  const SizedBox(height: AppSpacing.s),
                  Text(l10n.reminderHelpExactBody, style: AppTypography.body),
                  const SizedBox(height: AppSpacing.l),
                  Text(l10n.reminderHelpBattery, style: AppTypography.title),
                  const SizedBox(height: AppSpacing.s),
                  Text(l10n.reminderHelpBatteryBody, style: AppTypography.body),
                  const SizedBox(height: AppSpacing.l),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final sync =
                          ref.read(medicineReminderSyncControllerProvider);
                      if (sync != null) {
                        await sync.requestPermissions();
                      } else {
                        await ref
                            .read(notificationSchedulerProvider)
                            .requestPermissions();
                      }
                    },
                    icon: const Icon(Icons.settings_outlined),
                    label: Text(l10n.reminderOpenSettings),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.pageInset),
              child: AppButton(
                text: l10n.commonDone,
                onPressed: () => context.go(AppRoutes.settings),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
