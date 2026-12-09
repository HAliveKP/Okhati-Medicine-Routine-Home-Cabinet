import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/utils/clock.dart';
import '../../domain/models/medicine.dart';
import '../../domain/repositories/medicine_repository.dart';
import '../../../reminders/domain/repositories/notification_scheduler.dart';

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
    this.scheduler,
    this.clock = const RealClock(),
  })
    : super(const MedicineDetailsState());

  final MedicineRepository repository;
  final String medicineId;
  final NotificationScheduler? scheduler;
  final Clock clock;

  Future<bool> setRemindersPaused(bool paused, {DateTime? resumeAt}) async {
    final medicine = state.medicine;
    if (medicine == null) return false;
    final updated = medicine.copyWith(
      remindersPaused: paused,
      remindersResumeAt: resumeAt,
      clearRemindersResumeAt: resumeAt == null,
    );
    try {
      if (paused) {
        await scheduler?.cancelMedicine(medicine.id);
      } else {
        await scheduler?.replaceSchedule(
          medicineId: medicine.id,
          title: medicine.name,
          body: medicine.doseInstruction ?? medicine.strength,
          dates: _futureDates(updated, clock.now()),
        );
      }
      if (!paused && resumeAt != null) {
        // A dated resume remains paused until the selected date.
      }
      try {
        await repository.updateMedicine(updated);
      } catch (_) {
        if (paused) {
          await scheduler?.replaceSchedule(
            medicineId: medicine.id,
            title: medicine.name,
            body: medicine.doseInstruction ?? medicine.strength,
            dates: _futureDates(medicine, clock.now()),
          );
        } else {
          await scheduler?.cancelMedicine(medicine.id);
        }
        rethrow;
      }
      state = state.copyWith(medicine: updated);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, hasError: false);
    try {
      final Medicine? medicine = await repository.getMedicine(medicineId);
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
      state = state.copyWith(
        isSaving: false,
        medicine: updated ?? medicine.takenOne(),
      );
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
      state = state.copyWith(isSaving: false, medicine: medicine);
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
        scheduler: ref.watch(notificationSchedulerProvider),
        clock: ref.watch(clockProvider),
      );
      viewModel.load();
      return viewModel;
    });

List<DateTime> _futureDates(Medicine medicine, DateTime now) {
  if (medicine.remindersPaused) return const [];
  final dates = <DateTime>[];
  for (var offset = 0; offset < 365; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    if (!medicine.isScheduleActiveAt(day)) continue;
    if (!medicine.reminderDays.contains(day.weekday - 1)) continue;
    for (final time in medicine.reminderTimes) {
      final parts = time.split(':');
      if (parts.length != 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null || hour > 23 || minute > 59) continue;
      final at = DateTime(day.year, day.month, day.day, hour, minute);
      if (at.isAfter(now)) dates.add(at);
    }
  }
  return dates;
}

