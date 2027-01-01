import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/settings/domain/app_preferences.dart';
import '../../../medicine/presentation/viewmodels/cabinet_view_model.dart';

class NotificationSettingsView extends ConsumerWidget {
  const NotificationSettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final prefs = ref.watch(notificationPreferencesProvider);
    final cabinet = ref.watch(cabinetViewModelProvider);
    final controller = ref.read(appSettingsControllerProvider);
    Future<void> save(AppPreferences value) async {
      try {
        await controller.setNotificationPreferences(value);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.commonRetry)),
          );
        }
      }
    }

    TimeOfDay time(int minutes) =>
        TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    Future<void> pickTime(bool start) async {
      final picked = await showTimePicker(
        context: context,
        initialTime:
            time(start ? prefs.quietStartMinutes : prefs.quietEndMinutes),
      );
      if (picked == null) return;
      final minutes = picked.hour * 60 + picked.minute;
      await save(
        start
            ? prefs.copyWith(quietStartMinutes: minutes)
            : prefs.copyWith(quietEndMinutes: minutes),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.notificationSettingsTitle),
        leading: BackButton(onPressed: () => context.go(AppRoutes.settings)),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: Text(l.notificationSettingsQuietHoursLabel),
            value: prefs.quietHoursEnabled,
            onChanged: (value) =>
                save(prefs.copyWith(quietHoursEnabled: value)),
          ),
          ListTile(
            title: Text(l.notificationQuietStart),
            trailing: Text(time(prefs.quietStartMinutes).format(context)),
            onTap: () => pickTime(true),
          ),
          ListTile(
            title: Text(l.notificationQuietEnd),
            trailing: Text(time(prefs.quietEndMinutes).format(context)),
            onTap: () => pickTime(false),
          ),
          ListTile(title: Text(l.notificationStyleTitle)),
          RadioGroup<NotificationStyle>(
            groupValue: prefs.notificationStyle,
            onChanged: (value) {
              if (value != null) {
                save(prefs.copyWith(notificationStyle: value));
              }
            },
            child: Column(
              children: [
                for (final style in NotificationStyle.values)
                  RadioListTile<NotificationStyle>(
                    value: style,
                    title: Text(
                      switch (style) {
                        NotificationStyle.sound => l.notificationStyleSound,
                        NotificationStyle.vibrate => l.notificationStyleVibrate,
                        NotificationStyle.silent => l.notificationStyleSilent,
                      },
                    ),
                  ),
              ],
            ),
          ),
          ListTile(title: Text(l.notificationMedicineToggles)),
          if (cabinet.isLoading)
            const Center(child: CircularProgressIndicator()),
          if (cabinet.hasError)
            TextButton(
              onPressed: () =>
                  ref.read(cabinetViewModelProvider.notifier).load(),
              child: Text(l.commonRetry),
            ),
          for (final medicine in cabinet.medicines)
            SwitchListTile(
              title: Text(medicine.name),
              value: !prefs.disabledMedicineIds.contains(medicine.id),
              onChanged: (enabled) {
                final ids = {...prefs.disabledMedicineIds};
                enabled ? ids.remove(medicine.id) : ids.add(medicine.id);
                save(prefs.copyWith(disabledMedicineIds: ids));
              },
            ),
        ],
      ),
    );
  }
}
