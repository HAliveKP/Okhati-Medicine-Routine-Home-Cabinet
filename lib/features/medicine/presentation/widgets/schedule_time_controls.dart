import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class ScheduleEditorSectionTitle extends StatelessWidget {
  const ScheduleEditorSectionTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: AppTypography.title.copyWith(color: AppColors.textSecondary),
      );
}

class ScheduleTimeEditor extends StatelessWidget {
  const ScheduleTimeEditor({
    super.key,
    required this.times,
    required this.addLabel,
    required this.removeLabel,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> times;
  final String addLabel;
  final String removeLabel;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppSpacing.s,
        runSpacing: AppSpacing.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final String time in times)
            InputChip(
              label: Text(
                time,
                style: AppTypography.title.copyWith(color: AppColors.primary),
              ),
              backgroundColor: AppColors.primaryTint,
              onDeleted: () => onRemove(time),
              deleteButtonTooltipMessage: removeLabel,
              side: BorderSide.none,
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          IconButton(
            tooltip: addLabel,
            onPressed: () => _chooseTime(context),
            icon: const Icon(Icons.add),
            color: AppColors.primary,
            constraints: const BoxConstraints(
              minWidth: AppSizes.minTouch,
              minHeight: AppSizes.minTouch,
            ),
          ),
        ],
      );

  Future<void> _chooseTime(BuildContext context) async {
    final TimeOfDay? selected = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (selected == null) return;
    final String time = '${selected.hour.toString().padLeft(2, '0')}:'
        '${selected.minute.toString().padLeft(2, '0')}';
    onAdd(time);
  }
}
