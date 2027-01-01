import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/async_state_view.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../history/presentation/history_provider.dart';
import '../../domain/models/dose.dart';
import '../viewmodels/today_view_model.dart';
import 'cabinet_summary_card.dart';
import 'dose_tile.dart';
import 'insight_card.dart';
import 'quick_action_tile.dart';
import 'today_header.dart';
import 'read_aloud_button.dart';

/// Layout composition for the Today feature.
class TodayDashboard extends StatelessWidget {
  const TodayDashboard({
    super.key,
    required this.state,
    required this.viewModel,
    required this.settings,
  });

  final TodayState state;
  final TodayViewModel viewModel;
  final AppSettingsController settings;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              TodayHeader(profileName: state.profileName, settings: settings),
              Expanded(
                child: TodayDoseContent(state: state, viewModel: viewModel),
              ),
            ],
          ),
        ),
      );
}

class TodayDoseContent extends StatelessWidget {
  const TodayDoseContent({
    super.key,
    required this.state,
    required this.viewModel,
  });

  final TodayState state;
  final TodayViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.hasError) {
      return AsyncStateView(
        state: AsyncState.error,
        errorTitle: l10n.commonErrorTitle,
        errorBody: l10n.commonErrorBody,
        onRetry: viewModel.load,
        child: const SizedBox.shrink(),
      );
    }
    if (state.doses.isEmpty) {
      if (state.stats.total == 0) {
        return RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/illustrations/onboarding_dose.png',
                      height: 116,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.todayEmptyTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.todayEmptyBody, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => context.push(AppRoutes.scan),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(l10n.todayScan),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => context.push(AppRoutes.addMedicine),
                        child: Text(l10n.todayAdd),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              CabinetSummaryCard(
                stats: state.stats,
                onTap: () => context.go(AppRoutes.cabinet),
              ),
              const SizedBox(height: 12),
              _TodayQuickActions(labels: l10n),
            ],
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: viewModel.load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.amberTint, AppColors.coralTint],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/illustrations/onboarding_dose.png',
                    height: 116,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.todayEmptyTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.todayEmptyBody, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.push(AppRoutes.scan),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.todayScan),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => context.push(AppRoutes.addMedicine),
                      child: Text(l10n.todayAdd),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CabinetSummaryCard(
              stats: state.stats,
              onTap: () => context.go(AppRoutes.cabinet),
            ),
            const SizedBox(height: 12),
            _TodayQuickActions(labels: l10n),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: TodayDoseList(state: state, viewModel: viewModel),
    );
  }
}

class TodayDoseList extends StatelessWidget {
  const TodayDoseList({
    super.key,
    required this.state,
    required this.viewModel,
  });

  final TodayState state;
  final TodayViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Dose> missedDoses = state.doses
        .where((d) => d.status == DoseStatus.missed)
        .toList(growable: false);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      children: [
        Row(
          children: [
            Expanded(child: SectionLabel(l10n.todayLabel)),
            ReadAloudButton(
              doses: state.doses
                  .where((dose) => dose.status == DoseStatus.due)
                  .toList(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (missedDoses.isNotEmpty) ...[
          _MissedBanner(count: missedDoses.length, l10n: l10n),
          const SizedBox(height: 12),
        ],
        for (final Dose dose in [
          ...state.doses.where((dose) => dose.status == DoseStatus.due),
          ...state.doses.where((dose) => dose.status != DoseStatus.due),
        ]) ...[
          _TodayDoseRow(dose: dose, viewModel: viewModel),
          const SizedBox(height: 12),
        ],
        CabinetSummaryCard(
          stats: state.stats,
          onTap: () => context.go(AppRoutes.cabinet),
        ),
        const SizedBox(height: 12),
        InsightCard(onTap: () => context.push(AppRoutes.weeklyInsight)),
        const SizedBox(height: 12),
        _TodayQuickActions(labels: l10n),
      ],
    );
  }
}

class _TodayDoseRow extends ConsumerWidget {
  const _TodayDoseRow({required this.dose, required this.viewModel});

  final Dose dose;
  final TodayViewModel viewModel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final DoseTileStatus tileStatus = switch (dose.status) {
      DoseStatus.taken => DoseTileStatus.taken,
      DoseStatus.due => DoseTileStatus.due,
      DoseStatus.upcoming => DoseTileStatus.upcoming,
      DoseStatus.missed => DoseTileStatus.missed,
    };
    return DoseTile(
      time: dose.timeLabel,
      name: dose.medicineName,
      detail: AppLocalizations.of(context)
          .doseDetail(dose.strength, dose.doseLabel),
      status: tileStatus,
      doseId: dose.id,
      medicineId: dose.medicineId,
      profileId: ref.watch(activeProfileIdProvider),
      scheduledAt: dose.scheduledAt,
      onTaken: dose.status == DoseStatus.due
          ? () async {
              try {
                final DateTime now = DateTime.now();
                final DateTime? takenAt = await showDialog<DateTime>(
                  context: context,
                  builder: (BuildContext dialogContext) =>
                      _ActualDoseDateTimeDialog(initial: now),
                );
                if (takenAt == null || !context.mounted) return false;
                final bool newlyLogged =
                    await viewModel.markTaken(dose.id, takenAt: takenAt);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      newlyLogged
                          ? l10n.doseMarkedTaken
                          : l10n.doseAlreadyLogged,
                    ),
                    action: newlyLogged
                        ? SnackBarAction(
                            label: l10n.doseUndo,
                            onPressed: () {
                              unawaited(viewModel.undoTaken(dose.id));
                            },
                          )
                        : null,
                  ),
                );
                return newlyLogged;
              } catch (_) {
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.commonErrorBody)),
                );
                rethrow;
              }
            }
          : null,
      onSnooze: dose.status == DoseStatus.due
          ? () => viewModel.snooze(dose.id)
          : null,
      onTap: () => context.push(AppRoutes.medicine(dose.medicineId)),
    );
  }
}

class _ActualDoseDateTimeDialog extends StatefulWidget {
  const _ActualDoseDateTimeDialog({required this.initial});

  final DateTime initial;

  @override
  State<_ActualDoseDateTimeDialog> createState() =>
      _ActualDoseDateTimeDialogState();
}

class _ActualDoseDateTimeDialogState extends State<_ActualDoseDateTimeDialog> {
  late DateTime _selected = widget.initial;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.doseLogActualTime),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(DateFormat.yMMMd(l10n.localeName).add_jm().format(_selected)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final DateTime? date = await showDatePicker(
                context: context,
                initialDate: _selected,
                firstDate: DateTime(2000),
                lastDate: widget.initial.add(const Duration(days: 1)),
              );
              if (date == null || !mounted) return;
              setState(
                () => _selected = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  _selected.hour,
                  _selected.minute,
                ),
              );
            },
            icon: const Icon(Icons.calendar_today),
            label: const Text('Date'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final TimeOfDay? time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(_selected),
              );
              if (time == null || !mounted) return;
              setState(
                () => _selected = DateTime(
                  _selected.year,
                  _selected.month,
                  _selected.day,
                  time.hour,
                  time.minute,
                ),
              );
            },
            icon: const Icon(Icons.schedule),
            label: const Text('Time'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Banner shown above the dose list when any dose today is missed.
class _MissedBanner extends StatelessWidget {
  const _MissedBanner({required this.count, required this.l10n});

  final int count;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.statusExpiringBackground,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_outlined,
                color: AppColors.statusExpiring,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.missedBannerTitle,
                      style: const TextStyle(
                        color: AppColors.statusExpiring,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      l10n.missedBannerBody(count),
                      style: const TextStyle(
                        color: AppColors.statusExpiring,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _TodayQuickActions extends StatelessWidget {
  const _TodayQuickActions({required this.labels});

  final AppLocalizations labels;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: QuickActionTile(
              icon: Icons.add,
              label: labels.todayAdd,
              onTap: () => context.push(AppRoutes.addMedicine),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: QuickActionTile(
              icon: Icons.photo_camera_outlined,
              label: labels.todayScan,
              onTap: () => context.push(AppRoutes.scan),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: QuickActionTile(
              icon: Icons.history,
              label: labels.todayHistory,
              onTap: () => context.push(AppRoutes.history),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: QuickActionTile(
              icon: Icons.chat_bubble_outline,
              label: labels.todayMediGuide,
              onTap: () => context.push(AppRoutes.mediGuide),
            ),
          ),
        ],
      );
}
