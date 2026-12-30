import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/settings/domain/app_preferences.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_top_bar.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale current = ref.watch(localeProvider);
    final bool largeText = ref.watch(textScaleProvider) > 1.0;
    final bool highContrast = ref.watch(highContrastProvider);
    final int warningDays = ref.watch(expiryWarningDaysProvider);
    final AppSettingsController settings = ref.read(
      appSettingsControllerProvider,
    );
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageInset,
                ),
                child: AppTopBar(
                  title: l10n.settingsTitle,
                  backLabel: l10n.commonBack,
                  onBack: () => context.go(AppRoutes.more),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.settingsLanguage, style: AppTypography.meta),
                    const SizedBox(height: AppSpacing.m),
                    _LanguageOption(
                      label: l10n.moreEnglish,
                      selected: current.languageCode == 'en',
                      onTap: () => settings.setLocale(const Locale('en')),
                    ),
                    const SizedBox(height: AppSpacing.s),
                    _LanguageOption(
                      label: l10n.moreNepali,
                      selected: current.languageCode == 'ne',
                      onTap: () => settings.setLocale(const Locale('ne')),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    Text(l10n.settingsTextSize, style: AppTypography.meta),
                    Material(
                      color: AppColors.background,
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.settingsTextSizeLabel),
                            value: largeText,
                            onChanged: settings.setLargeText,
                          ),
                          ListTile(
                            leading: const Icon(Icons.notifications_outlined),
                            title: Text(l10n.notificationSettingsTitle),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.go(AppRoutes.notificationSettings),
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.notifications_active_outlined,
                            ),
                            title: Text(l10n.settingsPermissionHelp),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.go(AppRoutes.permissionHelp),
                          ),
                          ListTile(
                            leading: const Icon(Icons.privacy_tip_outlined),
                            title: Text(l10n.settingsPrivacyNotice),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.go(AppRoutes.privacyAndData),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.settingsHighContrast),
                            subtitle: Text(l10n.settingsHighContrastDesc),
                            value: highContrast,
                            onChanged: settings.setHighContrast,
                          ),
                          ListTile(
                            leading:
                                const Icon(Icons.notifications_active_outlined),
                            title: Text(l10n.settingsPermissionHelp),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.go(AppRoutes.permissionHelp),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(l10n.settingsAccount, style: AppTypography.meta),
                    const SizedBox(height: AppSpacing.m),
                    Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        leading: const Icon(
                          Icons.delete_outline,
                          color: AppColors.statusExpiring,
                        ),
                        title: Text(
                          l10n.settingsDeleteAccount,
                          style: AppTypography.title.copyWith(
                            color: AppColors.statusExpiring,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go(AppRoutes.deleteAccount),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    Text(l10n.expiryWarningWindow, style: AppTypography.meta),
                    Material(
                      color: AppColors.background,
                      child: Wrap(
                        spacing: AppSpacing.s,
                        children: [
                          for (final days
                              in AppPreferences.expiryWarningOptions)
                            ChoiceChip(
                              label: Text(l10n.expiryWarningDays(days)),
                              selected: warningDays == days,
                              onSelected: (_) =>
                                  settings.setExpiryWarningDays(days),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: AppTypography.title)),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
