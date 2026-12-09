import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class ScheduleCourseDates extends StatelessWidget {
  const ScheduleCourseDates({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.onStartDate,
    required this.onEndDate,
    required this.onClearEndDate,
  });

  final DateTime startDate;
  final DateTime? endDate;
  final ValueChanged<DateTime> onStartDate;
  final ValueChanged<DateTime> onEndDate;
  final VoidCallback onClearEndDate;

  static final DateTime _firstDate = DateTime(1900);
  static final DateTime _lastDate = DateTime(2100);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateFormat format = DateFormat.yMMMd(l10n.localeName);
    return Column(
      children: [
        _CourseDateTile(
          label: l10n.scheduleCourseStart,
          value: format.format(startDate),
          onTap: () => _chooseStartDate(context),
        ),
        const SizedBox(height: AppSpacing.s),
        _CourseDateTile(
          label: l10n.scheduleCourseEnd,
          value: endDate == null
              ? l10n.scheduleNoEndDate
              : format.format(endDate!),
          onTap: () => _chooseEndDate(context),
          trailing: endDate == null
              ? null
              : IconButton(
                  tooltip: l10n.scheduleClearEndDate,
                  onPressed: onClearEndDate,
                  icon: const Icon(Icons.close),
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.minTouch,
                    minHeight: AppSizes.minTouch,
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _chooseStartDate(BuildContext context) async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: startDate,
      firstDate: _firstDate,
      lastDate: _lastDate,
    );
    if (date != null) onStartDate(date);
  }

  Future<void> _chooseEndDate(BuildContext context) async {
    final DateTime start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: endDate ?? start,
      firstDate: start,
      lastDate: _lastDate,
    );
    if (date != null) onEndDate(date);
  }
}

class _CourseDateTile extends StatelessWidget {
  const _CourseDateTile({
    required this.label,
    required this.value,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? trailing;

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
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.l),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: AppTypography.meta),
                        Text(value, style: AppTypography.title),
                      ],
                    ),
                  ),
                  trailing ??
                      const Padding(
                        padding: EdgeInsets.all(AppSpacing.l),
                        child: Icon(Icons.calendar_today_outlined),
                      ),
                ],
              ),
            ),
          ),
        ),
      );
}
