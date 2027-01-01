import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/utils/clock.dart';
import '../../domain/models/medicine.dart';
import '../../domain/models/medicine_status.dart';
import '../../domain/repositories/medicine_repository.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../../reminders/domain/reminder_scheduler.dart';

/// UI state for one medicine's details.
class MedicineDetailsState {
  const MedicineDetailsState({
    this.isLoading = true,
    this.hasError = false,
    this.isSaving = false,
    this.medicine,
    this.inventoryEvents = const <InventoryEvent>[],
  });

  final bool isLoading;
  final bool hasError;
  final bool isSaving;
  final Medicine? medicine;
  final List<InventoryEvent> inventoryEvents;

  MedicineDetailsState copyWith({
    bool? isLoading,
    bool? hasError,
    bool? isSaving,
    Medicine? medicine,
    List<InventoryEvent>? inventoryEvents,
    bool clearMedicine = false,
  }) {
    return MedicineDetailsState(
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      isSaving: isSaving ?? this.isSaving,
      medicine: clearMedicine ? null : medicine ?? this.medicine,
      inventoryEvents: inventoryEvents ?? this.inventoryEvents,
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
  }) : super(const MedicineDetailsState());

  final MedicineRepository repository;
  final String medicineId;
  final ReminderScheduler? scheduler;
  final Clock clock;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, hasError: false);
    try {
      final Medicine? medicine = await repository.getMedicine(medicineId);
      if (medicine != null &&
          medicine.remindersPaused &&
          medicine.remindersResumeAt != null &&
          !medicine.remindersResumeAt!.isAfter(clock.now())) {
        final Medicine resumed = medicine.copyWith(
          remindersPaused: false,
          clearRemindersResumeAt: true,
        );
        await repository.updateMedicine(resumed);
        await _replaceSchedule(resumed);
        state = state.copyWith(isLoading: false, medicine: resumed);
        return;
      }
      state = state.copyWith(isLoading: false, medicine: medicine);
      if (repository is InventoryRepository) {
        state = state.copyWith(
          inventoryEvents: await (repository as InventoryRepository)
              .inventoryEvents(medicineId),
        );
      }
    } catch (_) {
      state = state.copyWith(isLoading: false, hasError: true);
    }
  }

  Future<bool> restock(int amount, {String? note}) async {
    if (amount <= 0 || state.isSaving || repository is! InventoryRepository) {
      return false;
    }
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      final updated = await (repository as InventoryRepository)
          .restock(medicineId, amount, note: note);
      final events =
          await (repository as InventoryRepository).inventoryEvents(medicineId);
      state = state.copyWith(
        isSaving: false,
        medicine: updated,
        inventoryEvents: events,
      );
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<bool> setAlertAt(int value) async {
    final medicine = state.medicine;
    if (medicine == null || value < 0) return false;
    return updateMedicine(
      medicine.copyWith(
        alertAt: value,
        status: statusFor(
          quantity: medicine.quantity,
          expiryDate: medicine.expiryDate,
          now: clock.now(),
          alertAt: value,
        ),
      ),
    );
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
      await _replaceSchedule(medicine);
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
      pausedAt: paused ? clock.now() : null,
      clearPausedAt: !paused,
      remindersResumeAt: paused ? resumeAt : null,
      clearRemindersResumeAt: !paused || resumeAt == null,
    );
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      await repository.updateMedicine(updated);
      if (paused) {
        await scheduler?.pauseMedicine(
          medicineId,
          from: clock.now(),
          resumeAt: resumeAt,
        );
      } else {
        await scheduler?.resumeMedicine(updated, from: clock.now());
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
      await _replaceSchedule(updated);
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
      await scheduler?.pauseMedicine(medicineId, from: clock.now());
      await repository.deleteMedicine(medicineId);
      state = state.copyWith(isSaving: false, clearMedicine: true);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<void> _replaceSchedule(Medicine medicine) async {
    final ReminderScheduler? reminders = scheduler;
    if (reminders == null) return;
    if (medicine.remindersPaused || !medicine.alarmEnabled) {
      await reminders.pauseMedicine(medicine.id, from: clock.now());
      return;
    }
    await reminders.replaceFutureReminders(medicine, from: clock.now());
  }

  bool _isValidTime(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return false;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    return hour != null &&
        minute != null &&
        hour >= 0 &&
        hour <= 23 &&
        minute >= 0 &&
        minute <= 59;
  }
}

final medicineDetailsViewModelProvider = StateNotifierProvider.family<
    MedicineDetailsViewModel, MedicineDetailsState, String>((ref, id) {
  final MedicineDetailsViewModel viewModel = MedicineDetailsViewModel(
    repository: ref.watch(medicineRepositoryProvider),
    medicineId: id,
    scheduler: ref.watch(reminderSchedulerProvider),
    clock: ref.watch(clockProvider),
  );
  viewModel.load();
  return viewModel;
});
