import 'dart:async';

import '../../../family/presentation/active_profile_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/utils/clock.dart';
import '../../../medicine/domain/models/medicine.dart';
import '../../../medicine/domain/models/medicine_stats.dart';
import '../../../medicine/domain/repositories/medicine_repository.dart';
import '../../../medicine/domain/repositories/inventory_repository.dart';
import '../../../reminders/data/missed_dose_service.dart';
import '../../../reminders/domain/models/dose_log_request.dart';
import '../../../reminders/domain/repositories/notification_scheduler.dart';
import '../../domain/models/dose.dart';
import '../../domain/repositories/today_repository.dart';

/// UI state for the Today dashboard.
class TodayState {
  const TodayState({
    this.isLoading = true,
    this.hasError = false,
    this.profileName = '',
    this.doses = const <Dose>[],
    this.stats = MedicineStats.empty,
  });

  final bool isLoading;
  final bool hasError;
  final String profileName;
  final List<Dose> doses;
  final MedicineStats stats;

  TodayState copyWith({
    bool? isLoading,
    bool? hasError,
    String? profileName,
    List<Dose>? doses,
    MedicineStats? stats,
  }) {
    return TodayState(
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      profileName: profileName ?? this.profileName,
      doses: doses ?? this.doses,
      stats: stats ?? this.stats,
    );
  }
}

/// Holds Today state and actions. Never imports widgets.
class TodayViewModel extends StateNotifier<TodayState> {
  TodayViewModel({
    required this.todayRepository,
    required this.medicineRepository,
    this.notificationScheduler,
    this.clock = const RealClock(),
    this.profileId,
    this.missedDoseService,
    this.isManaged = false,
  }) : super(const TodayState());

  final TodayRepository todayRepository;
  final MedicineRepository medicineRepository;
  final NotificationScheduler? notificationScheduler;
  final Clock clock;
  final String? Function()? profileId;
  final MissedDoseService? missedDoseService;
  final bool isManaged;
  final Set<String> _markingDoses = <String>{};
  final Set<String> _undoingDoses = <String>{};
  StreamSubscription<List<Dose>>? _doseSubscription;

  void startWatching() {
    final repository = todayRepository;
    if (!mounted ||
        _doseSubscription != null ||
        repository is! LiveTodayRepository) {
      return;
    }
    _doseSubscription = (repository as LiveTodayRepository).watchDoses().listen(
      (doses) {
        if (mounted) {
          state =
              state.copyWith(isLoading: false, hasError: false, doses: doses);
        }
      },
      // Keep the last known routine visible while Firestore reconnects.
      onError: (Object error, StackTrace stackTrace) {},
    );
  }

  @override
  void dispose() {
    unawaited(_doseSubscription?.cancel());
    super.dispose();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, hasError: false);
    try {
      final List<Dose> doses = await todayRepository.listDoses();
      final List<Medicine> medicines = await medicineRepository.listMedicines();
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        doses: doses,
        stats: MedicineStats.fromMedicines(medicines),
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, hasError: true);
    }
  }

  /// Checks for missed doses and, if any are recorded, reloads the Today list.
  Future<void> checkMissedDoses() async {
    final MissedDoseService? service = missedDoseService;
    if (service == null || isManaged) return;
    final String? uid = profileId?.call();
    if (uid == null) return;
    try {
      final int written = await service.checkAndMarkMissedDoses(profileId: uid);
      if (written > 0) await _reload();
    } catch (_) {
      // Silently ignore — missed-dose check is best-effort.
    }
  }

  Future<bool> markTaken(String doseId, {DateTime? takenAt}) async {
    final Dose? dose = _doseById(doseId);
    if (dose == null ||
        dose.status == DoseStatus.taken ||
        !_markingDoses.add(doseId)) {
      return false;
    }
    try {
      Medicine? medicine;
      int doseAmount = dose.doseAmount;
      if (todayRepository is! InventoryUpdatingTodayRepository) {
        medicine = await medicineRepository.getMedicine(dose.medicineId);
        if (medicine == null || medicine.quantity < medicine.doseAmount) {
          return false;
        }
        doseAmount = medicine.doseAmount;
      }
      final bool newlyLogged = await todayRepository.markTaken(
        doseId,
        takenAt: takenAt,
      );
      if (newlyLogged && todayRepository is! InventoryUpdatingTodayRepository) {
        await medicineRepository.updateMedicine(
          medicine!.copyWith(quantity: medicine.quantity - doseAmount),
        );
      }
      if (newlyLogged) await _cancelNotificationSafely(dose);
      await _reload();
      return newlyLogged;
    } finally {
      _markingDoses.remove(doseId);
    }
  }

  Future<bool> undoTaken(String doseId) async {
    final Dose? dose = _doseById(doseId);
    if (dose == null ||
        dose.status != DoseStatus.taken ||
        !_undoingDoses.add(doseId)) {
      return false;
    }
    try {
      int doseAmount = dose.doseAmount;
      if (todayRepository is! InventoryUpdatingTodayRepository) {
        doseAmount = (await medicineRepository.getMedicine(dose.medicineId))
                ?.doseAmount ??
            doseAmount;
      }
      final bool undone = await todayRepository.undoTaken(doseId);
      if (undone && todayRepository is! InventoryUpdatingTodayRepository) {
        final Medicine? medicine =
            await medicineRepository.getMedicine(dose.medicineId);
        if (medicine != null) {
          if (medicineRepository is MedicineInventoryAuditRepository) {
            await (medicineRepository as MedicineInventoryAuditRepository)
                .recordInventoryEvent(
              medicineId: medicine.id,
              action: 'dose_undo',
              delta: doseAmount,
              before: medicine.quantity,
              after: medicine.quantity + doseAmount,
            );
          }
          await medicineRepository.updateMedicine(
            medicine.copyWith(quantity: medicine.quantity + doseAmount),
          );
        }
      }
      if (undone) await _reload();
      return undone;
    } finally {
      _undoingDoses.remove(doseId);
    }
  }

  Future<void> snooze(
    String doseId, {
    Duration by = const Duration(minutes: 15),
  }) async {
    final Dose? dose = _doseById(doseId);
    await todayRepository.snooze(doseId, by);
    final String? uid = profileId?.call();
    if (!isManaged &&
        dose != null &&
        notificationScheduler != null &&
        uid != null) {
      final Medicine? medicine =
          await medicineRepository.getMedicine(dose.medicineId);
      try {
        await notificationScheduler!.scheduleSnooze(
          request: DoseLogRequest(
            medicineId: dose.medicineId,
            scheduleId: dose.id,
            profileId: uid,
            scheduledAt: dose.scheduledAt,
            doseAmount: medicine?.doseAmount ?? 1,
            loggedBy: uid,
            notificationTitle: dose.medicineName,
            notificationBody: dose.doseLabel,
          ),
          snoozedUntil: clock.now().add(by),
        );
      } on MissingPluginException {
        // Isolated widget tests do not attach platform notification channels.
      }
    }
    await _reload();
  }

  Future<void> _cancelNotificationSafely(Dose dose) async {
    if (isManaged) return;
    final NotificationScheduler? scheduler = notificationScheduler;
    if (scheduler == null) return;
    try {
      await scheduler.cancelNotification(
        medicineId: dose.medicineId,
        at: dose.scheduledAt,
      );
    } on MissingPluginException {
      // Isolated widget tests do not attach platform notification channels.
    }
  }

  Dose? _doseById(String doseId) {
    for (final Dose dose in state.doses) {
      if (dose.id == doseId) return dose;
    }
    return null;
  }

  Future<void> _reload() async {
    final List<Dose> doses = await todayRepository.listDoses();
    final List<Medicine> medicines = await medicineRepository.listMedicines();
    if (!mounted) return;
    state = state.copyWith(
      isLoading: false,
      doses: doses,
      stats: MedicineStats.fromMedicines(medicines),
    );
  }
}

final todayViewModelProvider =
    StateNotifierProvider<TodayViewModel, TodayState>((ref) {
  final TodayViewModel viewModel = TodayViewModel(
    todayRepository: ref.watch(todayRepositoryProvider),
    medicineRepository: ref.watch(medicineRepositoryProvider),
    notificationScheduler: ref.watch(notificationSchedulerProvider),
    clock: ref.watch(clockProvider),
    missedDoseService: ref.watch(missedDoseServiceProvider),
    profileId: () => ref.read(activeProfileIdProvider),
    isManaged: ref.watch(activeProfileProvider) != null,
  );
  unawaited(viewModel.load().then((_) => viewModel.startWatching()));
  return viewModel;
});
