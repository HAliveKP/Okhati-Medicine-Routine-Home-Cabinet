import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../viewmodels/medicine_details_view_model.dart';
import 'schedule_editor_page.dart';
import 'schedule_time_controls.dart';

class MedicineReminderTimesPage extends ConsumerStatefulWidget {
  const MedicineReminderTimesPage({super.key, required this.medicineId});

  final String medicineId;

  @override
  ConsumerState<MedicineReminderTimesPage> createState() =>
      _MedicineReminderTimesPageState();
}

class _MedicineReminderTimesPageState
    extends ConsumerState<MedicineReminderTimesPage> {
  List<String>? _times;

  @override
  Widget build(BuildContext context) {
    final MedicineDetailsState state = ref.watch(
      medicineDetailsViewModelProvider(widget.medicineId),
    );
    final MedicineDetailsViewModel model = ref.read(
      medicineDetailsViewModelProvider(widget.medicineId).notifier,
    );
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<String>? savedTimes = state.medicine?.reminderTimes;
    if (_times == null && savedTimes != null) {
      _times = List<String>.of(savedTimes);
    }

    if (state.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (state.hasError || state.medicine == null) {
      return Scaffold(body: Center(child: Text(l10n.commonErrorBody)));
    }
    if (_times == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: AppTopBar(
                title: l10n.medicineDetailsReminders,
                backLabel: l10n.commonBack,
                onBack: () => context.pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                children: <Widget>[
                  Text(l10n.scheduleEditorTimes),
                  const SizedBox(height: AppSpacing.s),
                  ScheduleTimeEditor(
                    times: _times!,
                    addLabel: l10n.scheduleEditorAddTime,
                    removeLabel: l10n.scheduleEditorRemoveTime,
                    onAdd: _addTime,
                    onRemove: _removeTime,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.pageInset),
              child: AppButton(
                text: l10n.commonSave,
                onPressed: state.isSaving ? null : () => _save(model),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addTime(String time) {
    final List<String> times = List<String>.of(_times ?? <String>[]);
    if (times.contains(time) || times.length >= 6) return;
    times.add(time);
    times.sort();
    setState(() => _times = times);
  }

  void _removeTime(String time) => setState(() {
    _times = (_times ?? <String>[])
        .where((String item) => item != time)
        .toList();
  });

  Future<void> _save(MedicineDetailsViewModel model) async {
    final bool saved = await model.updateReminderTimes(_times ?? <String>[]);
    if (saved && mounted) context.go(AppRoutes.medicine(widget.medicineId));
  }
}
