import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/di/providers.dart';
import '../../domain/models/medicine.dart';
import '../viewmodels/medicine_details_view_model.dart';
import '../viewmodels/medicine_entry_provider.dart';
import '../viewmodels/medicine_entry_view_model.dart';
import '../widgets/schedule_editor_page.dart';

class ScheduleEditorView extends ConsumerStatefulWidget {
  const ScheduleEditorView({super.key, this.medicineId});

  final String? medicineId;

  @override
  ConsumerState<ScheduleEditorView> createState() => _ScheduleEditorViewState();
}

class _ScheduleEditorViewState extends ConsumerState<ScheduleEditorView> {
  String? _loadedMedicineId;

  @override
  Widget build(BuildContext context) {
    final MedicineEntryState state = ref.watch(medicineEntryViewModelProvider);
    final MedicineEntryViewModel model = ref.read(
      medicineEntryViewModelProvider.notifier,
    );
    final String? medicineId = widget.medicineId;
    if (medicineId == null) {
      return _page(
        state,
        model,
        onBack: () => context.pop(),
        onSave: () => context.pop(),
      );
    }

    final MedicineDetailsState details = ref.watch(
      medicineDetailsViewModelProvider(medicineId),
    );
    final Medicine? medicine = details.medicine;
    if (details.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (details.hasError || medicine == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: AppLocalizations.of(context).commonBack,
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(AppLocalizations.of(context).commonErrorBody),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_loadedMedicineId != medicineId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        model.loadSchedule(medicine);
        setState(() => _loadedMedicineId = medicineId);
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ScheduleEditorPage(
      state: state,
      model: model,
      onBack: () => context.pop(),
      onSave: () => _saveSchedule(model, medicineId, medicine),
    );
  }

  ScheduleEditorPage _page(
    MedicineEntryState state,
    MedicineEntryViewModel model, {
    required VoidCallback onBack,
    required VoidCallback onSave,
  }) =>
      ScheduleEditorPage(
        state: state,
        model: model,
        onBack: onBack,
        onSave: onSave,
      );

  Future<void> _saveSchedule(
    MedicineEntryViewModel model,
    String medicineId,
    Medicine medicine,
  ) async {
    final scheduleState = ref.read(medicineEntryViewModelProvider);
    final uniqueTimes = scheduleState.reminderTimes.toSet();
    if (scheduleState.reminderTimes.isEmpty ||
        uniqueTimes.length != scheduleState.reminderTimes.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppLocalizations.of(context).scheduleInvalidTimes)),
      );
      return;
    }
    final MedicineDetailsViewModel detailsModel = ref.read(
      medicineDetailsViewModelProvider(medicineId).notifier,
    );
    final updated = model.withCurrentSchedule(medicine);
    final now = ref.read(clockProvider).now();
    final dates = _upcomingDates(updated, now);
    final scheduler = ref.read(notificationSchedulerProvider);
    try {
      await scheduler.replaceSchedule(
        medicineId: updated.id,
        title: updated.name,
        body: updated.doseInstruction ?? updated.strength,
        dates: dates,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppLocalizations.of(context).scheduleSaveFailed)),
      );
      return;
    }
    final bool saved = await detailsModel.updateMedicine(updated);
    if (!mounted) return;
    if (saved) {
      context.pop();
    } else {
      await scheduler.replaceSchedule(
        medicineId: medicine.id,
        title: medicine.name,
        body: medicine.doseInstruction ?? medicine.strength,
        dates: _upcomingDates(medicine, now),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).commonErrorBody)),
      );
    }
  }

  List<DateTime> _upcomingDates(Medicine medicine, DateTime now) {
    final result = <DateTime>[];
    if (medicine.remindersPaused || medicine.reminderTimes.isEmpty)
      return result;
    for (var offset = 0; offset < 365; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      if (!medicine.isScheduleActiveAt(day)) continue;
      if (!medicine.reminderDays.contains(day.weekday - 1)) continue;
      for (final time in medicine.reminderTimes.toSet()) {
        final parts = time.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null || hour > 23 || minute > 59)
          continue;
        final at = DateTime(day.year, day.month, day.day, hour, minute);
        if (at.isAfter(now)) result.add(at);
      }
    }
    return result;
  }
}
