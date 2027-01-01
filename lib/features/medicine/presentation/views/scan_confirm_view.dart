import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../viewmodels/medicine_entry_provider.dart';
import '../widgets/medicine_entry_field.dart';

class ScanConfirmView extends ConsumerWidget {
  const ScanConfirmView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(medicineEntryViewModelProvider);
    final model = ref.read(medicineEntryViewModelProvider.notifier);
    final now = ref.read(clockProvider).now();
    final expiry = state.expiryDate == null
        ? ''
        : DateFormat.yMMMd(l10n.localeName).format(state.expiryDate!);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
              child: AppTopBar(
                title: l10n.scanConfirm,
                backLabel: l10n.commonBack,
                onBack: () => context.go(AppRoutes.scan),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                children: [
                  Text(l10n.scanConfirmAiNotice, style: AppTypography.body),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    label: l10n.addMedicineMedicineName,
                    value: state.name,
                    onChanged: model.setName,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    label: l10n.addMedicineStrength,
                    value: state.strength,
                    onChanged: model.setStrength,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    label: l10n.addMedicineType,
                    value: state.form,
                    onChanged: model.setForm,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    label: l10n.addMedicineQuantity,
                    value: state.quantity,
                    onChanged: model.setQuantity,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  MedicineEntryField(
                    key: ValueKey(expiry),
                    label: l10n.addMedicineExpiryDate,
                    value: expiry,
                    onChanged: (_) {},
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: state.expiryDate ?? now,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2099, 12, 31),
                      );
                      if (date != null) model.setExpiryDate(date);
                    },
                  ),
                  if (state.error) ...[
                    const SizedBox(height: AppSpacing.m),
                    Text(
                      l10n.scanConfirmRequired,
                      style: AppTypography.body
                          .copyWith(color: AppColors.statusExpiring),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.pageInset),
              child: Column(
                children: [
                  AppButton(
                    text: l10n.scanConfirmSave,
                    onPressed: state.isSaving
                        ? null
                        : () async {
                            if (await model.save() && context.mounted) {
                              context.go(AppRoutes.cabinet);
                            }
                          },
                  ),
                  const SizedBox(height: AppSpacing.s),
                  AppButton(
                    text: l10n.scanConfirmEditManual,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => context.go(AppRoutes.addMedicine),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
