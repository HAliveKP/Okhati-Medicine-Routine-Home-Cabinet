import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/settings/presentation/display_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_top_bar.dart';
import 'more_view.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final scale = ref.watch(textScaleProvider);
    final contrast = ref.watch(highContrastProvider);
    final speech = ref.watch(readAloudProvider);
    final dates = ref.watch(bikramSambatProvider);
    final settings = ref.read(appSettingsControllerProvider);
    return Material(
      color: AppColors.background,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTopBar(
                title: l10n.settingsTitle,
                backLabel: l10n.commonBack,
                onBack: () => context.go(AppRoutes.more),
              ),
              _section(l10n.settingsLanguage),
              _panel(
                Row(
                  children: [
                    for (final option in [
                      ('en', l10n.moreEnglish),
                      ('ne', l10n.moreNepali),
                    ])
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: locale.languageCode == option.$1
                                ? AppColors.textPrimary
                                : Colors.transparent,
                            foregroundColor: locale.languageCode == option.$1
                                ? AppColors.surface
                                : AppColors.textSecondary,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () =>
                              settings.setLocale(Locale(option.$1)),
                          child: Text(option.$2),
                        ),
                      ),
                  ],
                ),
                padding: const EdgeInsets.all(4),
              ),
              _section(l10n.settingsTextSize),
              _panel(
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.settingsTextSizeLabel,
                            style: AppTypography.title,
                          ),
                        ),
                        Text(
                          '${(scale * 100).round()}%',
                          style: AppTypography.button
                              .copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                    Slider(
                      value: scale.clamp(1.0, 1.5),
                      min: 1,
                      max: 1.5,
                      divisions: 5,
                      onChanged: settings.setTextScale,
                    ),
                  ],
                ),
              ),
              _toggle(
                Icons.visibility_outlined,
                l10n.settingsHighContrast,
                l10n.settingsHighContrastDesc,
                contrast,
                settings.setHighContrast,
              ),
              _toggle(Icons.record_voice_over_outlined, l10n.settingsReadAloud,
                  l10n.settingsReadAloudDesc, speech, (value) {
                ref.read(readAloudProvider.notifier).state = value;
                saveDisplayPreference(ref, 'app.readAloud', value);
              }),
              _toggle(
                  Icons.calendar_month_outlined,
                  locale.languageCode == 'ne'
                      ? 'विक्रम संवत् मिति'
                      : 'Bikram Sambat dates',
                  null,
                  dates, (value) {
                ref.read(bikramSambatProvider.notifier).state = value;
                saveDisplayPreference(ref, 'app.bikramSambat', value);
              }),
              _section(l10n.settingsAccount),
              _link(
                Icons.notifications_outlined,
                l10n.moreNotificationSettings,
                () => context.push(AppRoutes.notificationSettings),
              ),
              _link(
                Icons.shield_outlined,
                l10n.morePrivacyAndData,
                () => context.push(AppRoutes.privacyAndData),
              ),
              _link(
                Icons.notifications_active_outlined,
                l10n.settingsPermissionHelp,
                () => context.push(AppRoutes.permissionHelp),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => MoreView.confirmSignOut(context, ref, l10n),
                child: Text(l10n.settingsLogOut),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.statusExpiring,
                  side: const BorderSide(color: AppColors.statusExpiring),
                ),
                onPressed: () => context.push(AppRoutes.deleteAccount),
                child: Text(l10n.settingsDeleteAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 0, 8),
        child: Text(
          title,
          style: AppTypography.meta.copyWith(fontWeight: FontWeight.bold),
        ),
      );

  Widget _panel(
    Widget child, {
    EdgeInsets padding = const EdgeInsets.all(20),
  }) =>
      Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      );

  Widget _toggle(
    IconData icon,
    String title,
    String? subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          child: SwitchListTile(
            secondary: _icon(icon),
            title: Text(title, style: AppTypography.title),
            subtitle: subtitle == null
                ? null
                : Text(subtitle, style: AppTypography.body),
            value: value,
            onChanged: onChanged,
          ),
        ),
      );

  Widget _icon(IconData icon) => CircleAvatar(
        backgroundColor: AppColors.primaryTint,
        child: Icon(icon, color: AppColors.primary),
      );

  Widget _link(IconData icon, String title, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            leading: _icon(icon),
            title: Text(title, style: AppTypography.title),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        ),
      );
}
