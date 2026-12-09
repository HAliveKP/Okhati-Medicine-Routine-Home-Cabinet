import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toggle.dart';
import '../../../../core/widgets/async_state_view.dart';
import '../widgets/medicine_details_widgets.dart';
import '../../domain/models/medicine.dart';
import '../viewmodels/medicine_details_view_model.dart';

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
                              subtitle: _reminderSummary(medicine, l10n),
                              onTap: () => context.push(
                                AppRoutes.scheduleEditorFor(medicineId),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AppToggle(
                              title: l10n.medicineDetailsPauseReminders,
                              semanticLabel:
                                  l10n.medicineDetailsPauseReminders,
                              value: medicine.remindersPaused,
                              subtitle: medicine.remindersPaused
                                  ? l10n.medicineDetailsRemindersPaused
                                  : l10n.medicineDetailsRemindersActive,
                              icon: Icons.notifications_off_outlined,
                              onChanged: state.isSaving
                                  ? (_) {}
                                  : (bool paused) async {
                                      await viewModel.setRemindersPaused(paused);
                                    },
                            ),
                            if (medicine.remindersPaused) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: state.isSaving
                                          ? null
                                          : () => _chooseResumeDate(
                                                context,
                                                viewModel,
                                                medicine.resumeAt,
                                              ),
                                      icon: const Icon(Icons.event),
                                      label: Text(medicine.resumeAt == null
                                          ? l10n.medicineDetailsSetResumeDate
                                          : l10n.medicineDetailsResumeOn(
                                              MaterialLocalizations.of(context)
                                                  .formatMediumDate(
                                                medicine.resumeAt!,
                                              ),
                                            )),
                                    ),
                                  ),
                                  if (medicine.resumeAt != null)
                                    IconButton(
                                      tooltip:
                                          l10n.medicineDetailsClearResumeDate,
                                      onPressed: state.isSaving
                                          ? null
                                          : () => viewModel
                                              .setRemindersPaused(true),
                                      icon: const Icon(Icons.close),
                                    ),
                                ],
                              ),
                            ],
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

  Future<void> _chooseResumeDate(
    BuildContext context,
    MedicineDetailsViewModel viewModel,
    DateTime? initialDate,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: initialDate ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10),
    );
    if (date != null) {
      await viewModel.setRemindersPaused(true, resumeAt: date);
    }
  }

  String _reminderSummary(Medicine medicine, AppLocalizations l10n) {
    if (medicine.isCourseEndedAt(DateTime.now())) {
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
