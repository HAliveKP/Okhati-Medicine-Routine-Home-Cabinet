import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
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
                              onTap: () =>
                                  context.push(AppRoutes.scheduleEditor),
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

  String _reminderSummary(Medicine medicine, AppLocalizations l10n) {
    if (medicine.reminderTimes.isEmpty) return l10n.medicineDetailsNotSet;
    return '${medicine.reminderTimes.join(' · ')} ${l10n.medicineDetailsDaily}';
  }
}
