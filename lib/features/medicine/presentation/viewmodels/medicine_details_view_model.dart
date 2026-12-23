import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/utils/clock.dart';
import '../../domain/models/medicine.dart';
import '../../domain/models/medicine_status.dart';
import '../../domain/repositories/medicine_repository.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../../reminders/domain/repositories/notification_scheduler.dart';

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
  final NotificationScheduler? scheduler;
  final Clock clock;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, hasError: false);
    try {
      final Medicine? medicine = await repository.getMedicine(medicineId);
      if (medicine != null &&
          medicine.remindersPaused &&
          (medicine.resumeAt ?? medicine.remindersResumeAt) != null &&
          !(medicine.resumeAt ?? medicine.remindersResumeAt)!
              .isAfter(clock.now())) {
        final Medicine resumed = medicine.copyWith(
          remindersPaused: false,
          clearResumeAt: true,
          clearRemindersResumeAt: true,
          clearPausedAt: true,
        );
        await repository.updateMedicine(resumed);
        await _replaceFutureSchedule(resumed);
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
    if (amount <= 0 || state.isSaving || repository is! InventoryRepository)
      return false;
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      final updated = await (repository as InventoryRepository)
          .restock(medicineId, amount, note: note);
      final events =
          await (repository as InventoryRepository).inventoryEvents(medicineId);
      state = state.copyWith(
          isSaving: false, medicine: updated, inventoryEvents: events);
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, hasError: true);
      return false;
    }
  }

  Future<bool> setAlertAt(int value) async {
    final medicine = state.medicine;
    if (medicine == null || value < 0) return false;
    return updateMedicine(medicine.copyWith(
      alertAt: value,
      status: statusFor(quantity: medicine.quantity, expiryDate: medicine.expiryDate, now: clock.now(), alertAt: value),
    ));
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
      await _replaceFutureSchedule(medicine);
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
      remindersResumeAt: paused ? resumeAt : null,
      clearRemindersResumeAt: !paused || resumeAt == null,
    );
    state = state.copyWith(isSaving: true, hasError: false);
    try {
      await repository.updateMedicine(updated);
      if (paused) {
        await scheduler?.cancelMedicine(medicineId);
      } else {
        await _replaceFutureSchedule(updated);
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
      await _replaceFutureSchedule(updated);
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

  Future<void> _replaceFutureSchedule(Medicine medicine) async {
    await scheduler?.replaceSchedule(
      medicineId: medicine.id,
      title: medicine.name,
      body: medicine.doseInstruction ?? medicine.strength,
      dates: _futureDates(medicine, clock.now()),
    );
  }
}

final medicineDetailsViewModelProvider = StateNotifierProvider.family<
    MedicineDetailsViewModel, MedicineDetailsState, String>((ref, id) {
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

bool _isValidTime(String value) =>
    RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value);
