import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class MedicineEntryField extends StatelessWidget {
  const MedicineEntryField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.icon,
    this.keyboardType,
    this.onTap,
    this.error = false,
    this.errorText,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  final TextInputType? keyboardType;
  final VoidCallback? onTap;
  final bool error;
  final String? errorText;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: error ? AppColors.statusExpiring : AppColors.line,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.button.copyWith(
                fontSize: 14,
                color: AppColors.primary,
              ),
            ),
            SizedBox(
              height: maxLines == 1 ? AppSizes.inputHeight : null,
              child: TextFormField(
                initialValue: value,
                onChanged: onChanged,
                onTap: onTap,
                readOnly: onTap != null,
                keyboardType: keyboardType,
                maxLines: maxLines,
                style: AppTypography.title.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  prefixIcon: icon == null ? null : Icon(icon),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
            ),
            if (error && errorText != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                errorText!,
                style: AppTypography.body
                    .copyWith(color: AppColors.statusExpiring),
              ),
            ],
          ],
        ),
      );
}

class MedicineEntryTile extends StatelessWidget {
  const MedicineEntryTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: AppSpacing.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.title),
                      Text(subtitle, style: AppTypography.body),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
}
