import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import '../viewmodels/medicine_entry_view_model.dart';
import 'schedule_course_dates.dart';
import 'schedule_editor_controls.dart';
import 'schedule_time_controls.dart';

class ScheduleEditorPage extends StatelessWidget {
  const ScheduleEditorPage({
    super.key,
    required this.state,
    required this.model,
    required this.onBack,
    required this.onSave,
  });

  final MedicineEntryState state;
  final MedicineEntryViewModel model;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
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
                title: l10n.scheduleEditorTitle,
                backLabel: l10n.commonBack,
                onBack: onBack,
              ),
            ),
            Expanded(
              child: ScheduleEditorList(state: state, model: model),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.pageInset),
              child: AppButton(text: l10n.commonSave, onPressed: onSave),
            ),
          ],
        ),
      ),
    );
  }
}

class ScheduleEditorList extends StatelessWidget {
  const ScheduleEditorList({
    super.key,
    required this.state,
    required this.model,
  });

  final MedicineEntryState state;
  final MedicineEntryViewModel model;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.s,
        AppSpacing.pageInset,
        AppSpacing.l,
      ),
      children: [
        ScheduleEditorSectionTitle(text: l10n.scheduleEditorTimes),
        const SizedBox(height: AppSpacing.s),
        ScheduleTimeEditor(
          times: state.reminderTimes,
          addLabel: l10n.scheduleEditorAddTime,
          removeLabel: l10n.scheduleEditorRemoveTime,
          onAdd: model.addReminderTime,
          onRemove: model.removeReminderTime,
        ),
        const SizedBox(height: AppSpacing.l),
        ScheduleEditorSectionTitle(text: l10n.scheduleEditorDays),
        const SizedBox(height: AppSpacing.s),
        ScheduleDayPicker(
          selected: state.days,
          labels: <String>[
            l10n.scheduleWeekdayMonday,
            l10n.scheduleWeekdayTuesday,
            l10n.scheduleWeekdayWednesday,
            l10n.scheduleWeekdayThursday,
            l10n.scheduleWeekdayFriday,
            l10n.scheduleWeekdaySaturday,
            l10n.scheduleWeekdaySunday,
          ],
          onToggle: model.toggleDay,
        ),
        const SizedBox(height: AppSpacing.l),
        ScheduleEditorSectionTitle(text: l10n.scheduleCourseDates),
        const SizedBox(height: AppSpacing.s),
        ScheduleCourseDates(
          startDate: state.courseStartDate ?? const RealClock().now(),
          endDate: state.courseEndDate,
          onStartDate: model.setCourseStartDate,
          onEndDate: model.setCourseEndDate,
          onClearEndDate: () => model.setCourseEndDate(null),
        ),
        const SizedBox(height: AppSpacing.l),
        ScheduleEditorSectionTitle(text: l10n.scheduleEditorDoseAmount),
        const SizedBox(height: AppSpacing.s),
        ScheduleDoseStepper(
          amount: state.doseAmount,
          label: l10n.scheduleDoseUnit(state.doseAmount),
          onChanged: model.setDoseAmount,
        ),
        const SizedBox(height: AppSpacing.m),
        Text(l10n.scheduleEditorNeverSuggests, style: AppTypography.body),
        const SizedBox(height: AppSpacing.l),
        ScheduleEditorSectionTitle(text: l10n.scheduleEditorAlertStyle),
        const SizedBox(height: AppSpacing.s),
        ScheduleAlertStylePicker(
          alarmEnabled: state.alarmEnabled,
          alarmLabel: l10n.scheduleAlarm,
          notificationLabel: l10n.scheduleNotification,
          onChanged: model.setAlarmEnabled,
        ),
        const SizedBox(height: AppSpacing.m),
        TextButton.icon(
          onPressed: () => GoRouter.of(context).push(AppRoutes.reminderHelp),
          icon: const Icon(Icons.help_outline),
          label: Text(l10n.reminderHelpTitle),
        ),
      ],
    );
  }
}
