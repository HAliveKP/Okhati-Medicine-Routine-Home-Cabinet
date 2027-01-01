import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/di/providers.dart';
import '../../../family/presentation/active_profile_provider.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../domain/models/medicine.dart';
import '../viewmodels/medicine_entry_provider.dart';
import '../viewmodels/medicine_entry_view_model.dart';
import '../widgets/medicine_entry_field.dart';
import '../widgets/medicine_photo_picker_widget.dart';

class AddMedicineView extends ConsumerStatefulWidget {
  const AddMedicineView({super.key, this.medicineId});

  final String? medicineId;

  @override
  ConsumerState<AddMedicineView> createState() => _AddMedicineViewState();
}

class _AddMedicineViewState extends ConsumerState<AddMedicineView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = ref.read(medicineEntryViewModelProvider.notifier);
      final medicineId = widget.medicineId;
      if (medicineId == null) {
        final state = ref.read(medicineEntryViewModelProvider);
        if (state.editingMedicineId == null &&
            state.name.isEmpty &&
            !state.hasScanDraft) {
          model.resetForAdd();
        }
      } else {
        model.loadForEdit(medicineId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final MedicineEntryState state = ref.watch(medicineEntryViewModelProvider);
    final MedicineEntryViewModel model = ref.read(
      medicineEntryViewModelProvider.notifier,
    );
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (state.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (widget.medicineId != null && state.error) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.commonErrorBody, style: AppTypography.body),
                const SizedBox(height: AppSpacing.m),
                AppButton(
                  text: l10n.commonRetry,
                  onPressed: () => model.loadForEdit(widget.medicineId!),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final String expiry = state.expiryDate == null
        ? ''
        : DateFormat.yMMMd(l10n.localeName).format(state.expiryDate!);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: AppTopBar(
                title: widget.medicineId == null
                    ? l10n.addMedicineTitle
                    : l10n.medicineDetailsEdit,
                backLabel: l10n.commonClose,
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.cabinet);
                  }
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.s,
                  AppSpacing.pageInset,
                  AppSpacing.l,
                ),
                children: [
                  if (widget.medicineId == null)
                    _ScanCallout(onTap: () => context.push(AppRoutes.scan)),
                  if (ref.watch(activeProfileProvider) == null &&
                      widget.medicineId != null &&
                      state.editingMedicineId != null) ...[
                    const SizedBox(height: AppSpacing.l),
                    MedicinePhotoPickerWidget(
                      medicineId: state.editingMedicineId!,
                      initialImageUrl: state.photoUrl,
                      onPhotoUploaded: model.setPhotoUrl,
                      onPhotoRemoved: model.removePhotoUrl,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    label: l10n.addMedicineMedicineName,
                    value: state.name,
                    icon: Icons.medication_outlined,
                    onChanged: model.setName,
                    error: state.error && state.name.trim().isEmpty,
                    errorText: l10n.scanConfirmRequired,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  Row(
                    children: [
                      Expanded(
                        child: MedicineEntryField(
                          label: l10n.addMedicineStrength,
                          value: state.strength,
                          onChanged: model.setStrength,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: MedicineEntryField(
                          label: l10n.addMedicineQuantity,
                          value: state.quantity,
                          onChanged: model.setQuantity,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    label: l10n.addMedicineExpiryDate,
                    value: expiry,
                    icon: Icons.event_available,
                    onChanged: (_) {},
                    onTap: () => _chooseExpiry(context, model),
                    error: state.error && state.expiryDate == null,
                    errorText: l10n.scanConfirmRequired,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryTile(
                    icon: Icons.sell_outlined,
                    title: state.conditionTags.isEmpty
                        ? l10n.addMedicineConditionTag
                        : state.conditionTags.join(', '),
                    subtitle: l10n.conditionTagsTitle,
                    onTap: () => context.push(AppRoutes.conditionTags),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryTile(
                    icon: Icons.alarm_outlined,
                    title: l10n.addMedicineSetReminder,
                    subtitle: state.reminderTimes.isEmpty
                        ? l10n.scheduleEditorTitle
                        : state.reminderTimes.join(' · '),
                    onTap: () => context.push(AppRoutes.scheduleEditor),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    child: ExpansionTile(
                      title: Text(
                        l10n.addMedicineAdditionalDetails,
                        style: AppTypography.title,
                      ),
                      childrenPadding: const EdgeInsets.all(AppSpacing.m),
                      children: [
                        _MedicineTypeField(
                          value: state.form,
                          onChanged: model.setForm,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        MedicineEntryField(
                          label: l10n.addMedicineDoseInstructions,
                          value: state.doseInstruction,
                          onChanged: model.setDoseInstruction,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        MedicineEntryField(
                          label: l10n.addMedicineAlertAt,
                          value: state.alertAt,
                          onChanged: model.setAlertAt,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        MedicineEntryField(
                          label: l10n.addMedicineNotes,
                          value: state.notes,
                          onChanged: model.setNotes,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                  if (state.error)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.m),
                      child: Text(
                        widget.medicineId == null
                            ? l10n.commonErrorBody
                            : l10n.medicineUpdateFailed,
                        style: AppTypography.body.copyWith(
                          color: AppColors.statusExpiring,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.pageInset),
              child: AppButton(
                text: widget.medicineId == null
                    ? l10n.addMedicineSave
                    : l10n.commonSave,
                onPressed: state.isSaving
                    ? null
                    : () => _saveMedicine(
                          context,
                          model,
                          l10n,
                          isEditing: widget.medicineId != null,
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveMedicine(
    BuildContext context,
    MedicineEntryViewModel model,
    AppLocalizations l10n, {
    required bool isEditing,
  }) async {
    final Medicine? duplicate = await model.findPotentialDuplicate();
    if (duplicate != null && context.mounted) {
      final bool? continueSaving = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.duplicateMedicineTitle),
          content: Text(l10n.duplicateMedicineMessage(duplicate.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.duplicateMedicineContinue),
            ),
          ],
        ),
      );
      if (continueSaving != true) return;
    }
    if (await model.save() && context.mounted) {
      if (isEditing) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.medicineUpdateSuccess)),
        );
        context.pop(true);
      } else {
        context.pop(true);
      }
    }
  }

  Future<void> _chooseExpiry(
    BuildContext context,
    MedicineEntryViewModel model,
  ) async {
    final DateTime now = ref.read(clockProvider).now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(now.year),
      lastDate: DateTime(now.year + 20),
    );
    if (date != null) model.setExpiryDate(date);
  }
}

class _MedicineTypeField extends StatelessWidget {
  const _MedicineTypeField({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final options = <String>['Tablet', 'Capsule', 'Syrup', 'Inhaler'];
    if (value.isNotEmpty && !options.contains(value)) options.add(value);
    String label(String form) => switch (form) {
          'Tablet' => l10n.medicineTypeTablet,
          'Capsule' => l10n.medicineTypeCapsule,
          'Syrup' => l10n.medicineTypeSyrup,
          'Inhaler' => l10n.medicineTypeInhaler,
          _ => form,
        };

    return DropdownButtonFormField<String>(
      initialValue: value.isEmpty ? null : value,
      decoration: InputDecoration(
        labelText: l10n.addMedicineType,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.controlRadius),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
      items: options
          .map(
            (form) => DropdownMenuItem(value: form, child: Text(label(form))),
          )
          .toList(growable: false),
      onChanged: (form) {
        if (form != null) onChanged(form);
      },
    );
  }
}

class _ScanCallout extends StatelessWidget {
  const _ScanCallout({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gradientEnd, AppColors.gradientStart],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  child: Icon(Icons.photo_camera_outlined),
                ),
                const SizedBox(width: AppSpacing.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.addMedicineScanPackage,
                        style:
                            AppTypography.title.copyWith(color: Colors.white),
                      ),
                      Text(
                        l10n.addMedicineScanSubtitle,
                        style: AppTypography.body.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
