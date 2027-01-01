import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../today/domain/models/dose.dart';
import '../../../today/presentation/viewmodels/today_view_model.dart';

/// Current reminders derived from the signed-in profile's routine.
class NotificationsView extends ConsumerWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(todayViewModelProvider);
    final reminders = state.doses
        .where(
          (dose) =>
              dose.status == DoseStatus.due || dose.status == DoseStatus.missed,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.todayNotifications),
        actions: [
          IconButton(
            tooltip: l.notificationSettingsTitle,
            onPressed: () => context.push(AppRoutes.notificationSettings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
              ? Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.read(todayViewModelProvider.notifier).load(),
                    child: Text(l.commonRetry),
                  ),
                )
              : reminders.isEmpty &&
                      state.stats.lowStock == 0 &&
                      state.stats.expired == 0
                  ? Center(child: Text(l.statusGood))
                  : ListView(
                      children: [
                        for (final dose in reminders)
                          ListTile(
                            leading: const Icon(Icons.notifications_outlined),
                            title: Text(dose.medicineName),
                            subtitle: Text(
                              '${dose.timeLabel} · ${dose.status == DoseStatus.missed ? l.doseMissed : l.statusDue}',
                            ),
                            onTap: () => context
                                .push(AppRoutes.medicine(dose.medicineId)),
                          ),
                        if (state.stats.lowStock > 0 || state.stats.expired > 0)
                          ListTile(
                            leading: const Icon(Icons.medication_outlined),
                            title: Text(
                              '${l.statusLowStock}: ${state.stats.lowStock} · ${l.statusExpired}: ${state.stats.expired}',
                            ),
                            onTap: () => context.go(AppRoutes.cabinet),
                          ),
                      ],
                    ),
    );
  }
}
