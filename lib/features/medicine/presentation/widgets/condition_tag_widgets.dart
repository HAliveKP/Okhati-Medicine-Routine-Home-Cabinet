import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class ConditionTagOption {
  const ConditionTagOption(this.label, this.color);

  final String label;
  final Color color;
}

List<ConditionTagOption> conditionTagOptions(AppLocalizations l10n) =>
    <ConditionTagOption>[
      ConditionTagOption(l10n.conditionTagCold, AppColors.statusLowStock),
      ConditionTagOption(l10n.conditionTagAllergy, AppColors.statusGood),
      ConditionTagOption(l10n.conditionTagPain, AppColors.statusExpiring),
      ConditionTagOption(l10n.conditionTagVitamin, AppColors.statusDue),
      ConditionTagOption(l10n.conditionTagBloodPressure, AppColors.primary),
    ];

class ConditionTagTile extends StatelessWidget {
  const ConditionTagTile({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ConditionTagOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? AppSizes.selectedBorderWidth : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          child: SizedBox(
            height: AppSizes.buttonHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
              child: Row(
                children: [
                  Icon(Icons.circle, size: AppSpacing.l, color: option.color),
                  const SizedBox(width: AppSpacing.l),
                  Expanded(
                    child: Text(option.label, style: AppTypography.title),
                  ),
                  if (selected)
                    const Icon(Icons.check, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ),
      );
}

class ConditionTagCreateButton extends StatelessWidget {
  const ConditionTagCreateButton({super.key, required this.onCreate});

  final ValueChanged<String> onCreate;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return TextButton.icon(
      onPressed: () => _create(context, l10n),
      icon: const Icon(Icons.add),
      label: Text(l10n.conditionTagsNewTag),
    );
  }

  Future<void> _create(BuildContext context, AppLocalizations l10n) async {
    final TextEditingController controller = TextEditingController();
    final String? value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.conditionTagsNewTag),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.conditionTagsTitle),
        ),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => dialogContext.pop(controller.text.trim()),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value.isNotEmpty) onCreate(value);
  }
}
