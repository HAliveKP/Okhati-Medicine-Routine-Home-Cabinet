import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_state_view.dart';
import '../widgets/medicine_details_widgets.dart';
import '../../domain/models/medicine.dart';
import '../viewmodels/medicine_details_view_model.dart';
import '../widgets/medicine_history_section.dart';

/// One medicine, its label dose and adherence shortcuts.
class MedicineDetailsView extends ConsumerWidget {
  const MedicineDetailsView({super.key, required this.medicineId});

  final String medicineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MedicineDetailsState state = ref.watch(
      medicineDetailsViewModelProvider(medicineId),
    );
    final MedicineDetailsViewModel viewModel = ref.read(
      medicineDetailsViewModelProvider(medicineId).notifier,
    );
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Medicine? medicine = state.medicine;

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MedicineDetailsHeader(
              title: medicine?.name ?? '',
              onEdit: () => _editMedicine(context, viewModel),
            ),
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.hasError || medicine == null
                      ? AsyncStateView(
                          state: AsyncState.error,
                          errorTitle: l10n.commonErrorTitle,
                          errorBody: l10n.commonErrorBody,
                          onRetry: viewModel.load,
                          child: const SizedBox.shrink(),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          children: [
                            MedicineDetailsSummaryCard(medicine: medicine),
                            const SizedBox(height: 12),
                            MedicineDetailsStatsRow(medicine: medicine),
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.notifications_active_outlined,
                                        ),
                                        const Text('Low stock alert'),
                                        Text('${medicine.alertAt}'),
                                      ],
                                    ),
                                    Slider(
                                      value: medicine.alertAt
                                          .toDouble()
                                          .clamp(0, 100)
                                          .toDouble(),
                                      min: 0,
                                      max: 100,
                                      divisions: 100,
                                      label: '${medicine.alertAt}',
                                      onChanged: state.isSaving ? null : (_) {},
                                      onChangeEnd: state.isSaving
                                          ? null
                                          : (value) => viewModel
                                              .setAlertAt(value.round()),
                                    ),
                                    if (medicine.quantity <= medicine.alertAt)
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: Chip(
                                          avatar: const Icon(
                                            Icons.warning_amber_rounded,
                                            size: 18,
                                          ),
                                          label: Text(
                                            'Low stock · ${medicine.quantity} remaining',
                                          ),
                                          backgroundColor: AppColors
                                              .statusExpiring
                                              .withValues(alpha: 0.12),
                                          side: BorderSide.none,
                                        ),
                                      )
                                    else
                                      const Text(
                                        'Stock is above the alert threshold',
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: state.isSaving
                                  ? null
                                  : () => _restock(context, viewModel),
                              icon: const Icon(Icons.add_box_outlined),
                              label: const Text('Quick restock'),
                            ),
                            if (state.inventoryEvents.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                'Inventory activity',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              for (final event in state.inventoryEvents.take(8))
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '${event.action.replaceAll('_', ' ')} · ${event.delta > 0 ? '+' : ''}${event.delta}',
                                  ),
                                  subtitle: Text(
                                    '${event.before} → ${event.after}${event.at == null ? '' : ' · ${DateFormat.yMMMd(l10n.localeName).add_jm().format(event.at!)}'}',
                                  ),
                                ),
                            ],
                            const SizedBox(height: 12),
                            MedicineDetailsDoseCard(medicine: medicine),
                            const SizedBox(height: 12),
                            MedicineDetailsActionRow(
                              icon: Icons.sell_outlined,
                              title: l10n.medicineDetailsConditionTag,
                              subtitle: l10n.medicineDetailsNotDiagnosis,
                              trailing: medicine.allConditionTags.isEmpty
                                  ? null
                                  : medicine.allConditionTags.join(', '),
                              onTap: () => context.push(
                                AppRoutes.conditionTagsFor(medicineId),
                              ),
                            ),
                            const SizedBox(height: 12),
                            MedicineDetailsActionRow(
                              icon: Icons.alarm,
                              title: l10n.medicineDetailsReminders,
                              subtitle: _reminderSummary(
                                medicine,
                                l10n,
                                ref.read(clockProvider).now(),
                              ),
                              onTap: () => context.push(
                                AppRoutes.scheduleEditorFor(medicineId),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Material(
                              color: AppColors.background,
                              child: SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  medicine.remindersPaused
                                      ? l10n.reminderPausedLabel
                                      : l10n.reminderPauseLabel,
                                ),
                                subtitle: medicine.remindersPaused &&
                                        medicine.remindersResumeAt != null
                                    ? Text(
                                        l10n.reminderResumeDate(
                                          DateFormat.yMMMd(l10n.localeName)
                                              .format(
                                            medicine.remindersResumeAt!,
                                          ),
                                        ),
                                      )
                                    : null,
                                value: medicine.remindersPaused,
                                onChanged: (paused) async {
                                  DateTime? resumeAt;
                                  if (paused) {
                                    resumeAt = await showDatePicker(
                                      context: context,
                                      initialDate:
                                          ref.read(clockProvider).now(),
                                      firstDate: DateTime(
                                        ref.read(clockProvider).now().year,
                                        ref.read(clockProvider).now().month,
                                        ref.read(clockProvider).now().day,
                                      ),
                                      lastDate: DateTime(2100),
                                    );
                                    if (resumeAt == null) return;
                                  }
                                  final success =
                                      await viewModel.setRemindersPaused(
                                    paused,
                                    resumeAt: resumeAt,
                                  );
                                  if (!success && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.scheduleSaveFailed),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            MedicineDetailsActionRow(
                              icon: Icons.history,
                              title: l10n.medicineDetailsLast7Days,
                              subtitle: l10n.medicineDetailsTakenMissed(
                                medicine.takenLast7Days,
                                medicine.missedLast7Days,
                              ),
                              onTap: () => context.push(AppRoutes.history),
                            ),
                            const SizedBox(height: 12),
                            MedicineHistorySection(medicineId: medicine.id),
                            const SizedBox(height: 12),
                            AppButton(
                              text: medicine.quantity <= 0
                                  ? l10n.medicineDetailsNoDoses
                                  : l10n.medicineDetailsMarkTaken,
                              icon: medicine.quantity <= 0 ? null : Icons.check,
                              onPressed: medicine.quantity <= 0
                                  ? null
                                  : () async {
                                      final bool taken =
                                          await viewModel.markTaken();
                                      if (taken && context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              l10n.medicineDetailsTakenSnack,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: state.isSaving
                                  ? null
                                  : () => _confirmDelete(
                                        context,
                                        viewModel,
                                        medicine.name,
                                        l10n,
                                      ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(56),
                                foregroundColor: AppColors.statusExpiring,
                                side: const BorderSide(
                                  color: AppColors.statusExpiring,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline),
                              label: Text(l10n.commonDelete),
                            ),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editMedicine(
    BuildContext context,
    MedicineDetailsViewModel viewModel,
  ) async {
    final bool? saved = await context.push<bool>(
      '${AppRoutes.addMedicine}?medicineId=${Uri.encodeQueryComponent(medicineId)}',
    );
    if (saved == true) await viewModel.load();
  }

  Future<void> _restock(
    BuildContext context,
    MedicineDetailsViewModel viewModel,
  ) async {
    final quantityController = TextEditingController();
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restock medicine'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity to add'),
                validator: (value) {
                  final amount = int.tryParse(value?.trim() ?? '');
                  return amount == null || amount <= 0
                      ? 'Enter a quantity greater than zero'
                      : null;
                },
              ),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Add stock'),
          ),
        ],
      ),
    );
    if (accepted == true && context.mounted) {
      final ok = await viewModel.restock(
        int.parse(quantityController.text.trim()),
        note: noteController.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok ? 'Stock updated' : 'Could not update stock'),
          ),
        );
      }
    }
    quantityController.dispose();
    noteController.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MedicineDetailsViewModel viewModel,
    String medicineName,
    AppLocalizations l10n,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.medicineDeleteTitle),
        content: Text(l10n.medicineDeleteMessage(medicineName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.statusExpiring,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    if (await viewModel.deleteMedicine()) {
      if (!context.mounted) return;
      context.go(AppRoutes.cabinet);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.medicineDeleteSuccess)),
      );
    } else if (context.mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.medicineDeleteFailed)),
      );
    }
  }

  String _reminderSummary(
    Medicine medicine,
    AppLocalizations l10n,
    DateTime now,
  ) {
    if (medicine.isCourseEndedAt(now)) {
      return l10n.scheduleCourseInactive;
    }
    if (medicine.reminderTimes.isEmpty) return l10n.medicineDetailsNotSet;
    final List<String> labels = <String>[
      l10n.scheduleWeekdayMonday,
      l10n.scheduleWeekdayTuesday,
      l10n.scheduleWeekdayWednesday,
      l10n.scheduleWeekdayThursday,
      l10n.scheduleWeekdayFriday,
      l10n.scheduleWeekdaySaturday,
      l10n.scheduleWeekdaySunday,
    ];
    final List<String> selectedDays = <String>[
      for (int index = 0; index < labels.length; index++)
        if (medicine.reminderDays.contains(index)) labels[index],
    ];
    if (selectedDays.isEmpty) return l10n.medicineDetailsNotSet;
    final String frequency = medicine.reminderDays.length == 7
        ? l10n.medicineDetailsDaily
        : selectedDays.join(', ');
    return '${medicine.reminderTimes.join(' · ')} · $frequency'
        '${_courseDateSummary(medicine, l10n)}';
  }

  String _courseDateSummary(Medicine medicine, AppLocalizations l10n) {
    final DateFormat dateFormat = DateFormat.yMMMd(l10n.localeName);
    final List<String> dates = <String>[
      if (medicine.courseStartDate != null)
        l10n.scheduleStartsOn(dateFormat.format(medicine.courseStartDate!)),
      if (medicine.courseEndDate != null)
        l10n.scheduleEndsOn(dateFormat.format(medicine.courseEndDate!)),
    ];
    return dates.isEmpty ? '' : ' · ${dates.join(' · ')}';
  }
}
