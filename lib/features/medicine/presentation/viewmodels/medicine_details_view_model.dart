import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/utils/clock.dart';
import '../../../reminders/domain/reminder_scheduler.dart';
import '../../domain/models/medicine.dart';
import '../../domain/repositories/medicine_repository.dart';

/// UI state for one medicine's details.
class MedicineDetailsState {
  const MedicineDetailsState({
    this.isLoading = true,
    this.hasError = false,
    this.isSaving = false,
    this.medicine,
  });

  final bool isLoading;
  final bool hasError;
  final bool isSaving;
  final Medicine? medicine;

  MedicineDetailsState copyWith({
    bool? isLoading,
    bool? hasError,
    bool? isSaving,
    Medicine? medicine,
    bool clearMedicine = false,
  }) {
    return MedicineDetailsState(
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      isSaving: isSaving ?? this.isSaving,
      medicine: clearMedicine ? null : medicine ?? this.medicine,
    );
  }
}

/// Holds one medicine and the mark-taken action. Never imports widgets.
class MedicineDetailsViewModel extends StateNotifier<MedicineDetailsState> {
  MedicineDetailsViewModel({
    required this.repository,
    required this.medicineId,
    required this.scheduler,
    required this.clock,
  }) : super(const MedicineDetailsState());

  final MedicineRepository repository;
  final String medicineId;
  final ReminderScheduler scheduler;
  final Clock clock;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, hasError: false);
    try {
      final Medicine? medicine = await repository.getMedicine(medicineId);
      if (medicine != null &&
          medicine.remindersPaused &&
          medicine.resumeAt != null &&
          !medicine.resumeAt!.isAfter(clock.now())) {
        final Medicine resumed = medicine.copyWith(
          remindersPaused: false,
          clearResumeAt: true,
          clearPausedAt: true,
        );
        await repository.updateMedicine(resumed);
        await scheduler.resumeMedicine(resumed, from: clock.now());
        state = state.copyWith(isLoading: false, medicine: resumed);
        return;
      }
      state = state.copyWith(isLoading: false, medicine: medicine);
    } catch (_) {
      state = state.copyWith(isLoading: false, hasError: true);
    }
  }

  /// Decrements the quantity by one. Does nothing when no dose is left.
  Future<bool> markTaken() async {
    final Medicine? medicine = state.medicine;
    if (medicine == null || medicine.quantity <= 0 || state.isSaving) {
      return false;
    }
    state = state.copyWith(isSaving: true);
    try {
      await repository.markTaken(medicineId);
      final Medicine? updated = await repository.getMedicine(medicineId);
      state = state.copyWith(isSaving: false, medicine: updated);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<bool> updateMedicine(Medicine medicine) async {
    if (medicine.id != medicineId || state.medicine == null || state.isSaving) {
      return false;
    }
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      await repository.updateMedicine(medicine);
      await scheduler.replaceFutureReminders(medicine, from: clock.now());
      state = state.copyWith(isSaving: false, medicine: medicine);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<bool> setRemindersPaused(bool paused, {DateTime? resumeAt}) async {
    final Medicine? medicine = state.medicine;
    if (medicine == null || state.isSaving) return false;
    final Medicine updated = medicine.copyWith(
      remindersPaused: paused,
      resumeAt: paused ? resumeAt : null,
      clearResumeAt: !paused || resumeAt == null,
      pausedAt: paused ? medicine.pausedAt ?? clock.now() : null,
      clearPausedAt: !paused,
    );
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      await repository.updateMedicine(updated);
      if (paused) {
        await scheduler.pauseMedicine(
          medicineId,
          from: clock.now(),
          resumeAt: resumeAt,
        );
      } else {
        await scheduler.resumeMedicine(updated, from: clock.now());
      }
      state = state.copyWith(isSaving: false, medicine: updated);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<bool> updateReminderTimes(List<String> times) async {
    final Medicine? medicine = state.medicine;
    if (medicine == null || state.isSaving) return false;
    final List<String> normalized = times.toSet().toList()..sort();
    if (normalized.any((String time) => !_isValidTime(time))) return false;
    final Medicine updated = medicine.copyWith(reminderTimes: normalized);
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      await repository.updateMedicine(updated);
      await scheduler.replaceFutureReminders(updated, from: clock.now());
      state = state.copyWith(isSaving: false, medicine: updated);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<bool> deleteMedicine() async {
    if (state.medicine == null || state.isSaving) return false;
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      await repository.deleteMedicine(medicineId);
      state = state.copyWith(isSaving: false, clearMedicine: true);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }
}

final medicineDetailsViewModelProvider =
    StateNotifierProvider.family<
      MedicineDetailsViewModel,
      MedicineDetailsState,
      String
    >((ref, id) {
      final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
        repository: ref.watch(medicineRepositoryProvider),
        medicineId: id,
        scheduler: ref.watch(reminderSchedulerProvider),
        clock: ref.watch(clockProvider),
      );
      viewModel.load();
      return viewModel;
    });

bool _isValidTime(String value) {
  final RegExpMatch? match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value);
  if (match == null) return false;
  final int hour = int.parse(match.group(1)!);
  final int minute = int.parse(match.group(2)!);
  return hour < 24 && minute < 60;
}
