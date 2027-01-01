import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../../history/domain/models/dose_log.dart';
import '../../history/domain/repositories/dose_history_repository.dart';
import '../../medicine/domain/models/medicine.dart';
import '../../medicine/domain/models/expiry_warning.dart';
import '../../medicine/domain/repositories/expiry_notification_scheduler.dart';
import '../../medicine/domain/repositories/medicine_repository.dart';
import '../domain/models/dose_log_request.dart';
import '../domain/repositories/notification_scheduler.dart';

/// Rebuilds local reminders from the signed-in user's saved medicines and logs.
/// This is the single synchronization path for scheduled and snoozed alerts.
class MedicineReminderSyncController with WidgetsBindingObserver {
  MedicineReminderSyncController({
    required MedicineRepository medicines,
    required DoseHistoryRepository doseHistory,
    required FirebaseAuth auth,
    required NotificationScheduler scheduler,
    required DateTime Function() now,
    ExpiryNotificationScheduler? expiryScheduler,
    int warningDays = 30,
  })  : _medicines = medicines,
        _doseHistory = doseHistory,
        _auth = auth,
        _scheduler = scheduler,
        _now = now,
        _expiryScheduler = expiryScheduler,
        _warningDays = warningDays;

  final MedicineRepository _medicines;
  final DoseHistoryRepository _doseHistory;
  final FirebaseAuth _auth;
  final NotificationScheduler _scheduler;
  final DateTime Function() _now;
  final ExpiryNotificationScheduler? _expiryScheduler;
  final int _warningDays;
  StreamSubscription<List<Medicine>>? _subscription;
  StreamSubscription<User?>? _authSubscription;
  Future<void> _syncQueue = Future<void>.value();

  Future<void> start() async {
    await _scheduler.initialize();
    WidgetsBinding.instance.addObserver(this);
    await _subscription?.cancel();
    _subscription = _medicines.watchMedicines().listen(
      _onMedicinesChanged,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Medicine reminder sync could not read the cabinet: $error');
      },
    );
    await _authSubscription?.cancel();
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user == null) {
        unawaited(_subscription?.cancel());
        _subscription = null;
        unawaited(_scheduler.cancelAll());
      } else {
        _watchMedicines();
        unawaited(_refreshFromRepository());
      }
    });
  }

  void _watchMedicines() {
    if (_subscription != null) return;
    _subscription = _medicines.watchMedicines().listen(
      _onMedicinesChanged,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Medicine reminder sync could not read the cabinet: $error');
      },
    );
  }

  Future<void> stopAndClear() async {
    await _subscription?.cancel();
    _subscription = null;
    await _scheduler.cancelAll();
  }

  Future<bool> requestPermissions() => _scheduler.requestPermissions();

  Future<bool> requestNotificationsPermission() => requestPermissions();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshFromRepository());
    }
  }

  void _onMedicinesChanged(List<Medicine> medicines) {
    final String? userId = _auth.currentUser?.uid;
    _syncQueue = _syncQueue.then((_) => _synchronize(userId, medicines));
    _syncQueue = _syncQueue.catchError((Object error, StackTrace stackTrace) {
      debugPrint('Medicine reminders could not be synchronized: $error');
      debugPrintStack(stackTrace: stackTrace);
    });
  }

  Future<void> _refreshFromRepository() async {
    try {
      final List<Medicine> medicines = await _medicines.listMedicines();
      _onMedicinesChanged(medicines);
      await _syncQueue;
    } on Object catch (error, stackTrace) {
      debugPrint('Medicine reminders could not be refreshed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> refresh() => _refreshFromRepository();

  Future<void> _synchronize(
    String? userId,
    List<Medicine> savedMedicines,
  ) async {
    final DateTime now = _now();
    if (userId == null) {
      await _scheduler.cancelAll();
      return;
    }
    // Expiry alerts are independent of dose history and dose scheduling.
    try {
      await _expiryScheduler?.replaceExpiryWarnings(
        planExpiryWarnings(savedMedicines, now: now, warningDays: _warningDays),
      );
    } on Object catch (error) {
      debugPrint('Expiry warnings could not be scheduled: $error');
    }

    final Map<String, Medicine> activeMedicines = <String, Medicine>{};
    for (Medicine medicine in savedMedicines) {
      if (medicine.remindersPaused) {
        final DateTime? resumeAt = medicine.remindersResumeAt;
        if (resumeAt == null || now.isBefore(resumeAt)) continue;
        medicine = medicine.copyWith(
          remindersPaused: false,
          clearRemindersResumeAt: true,
        );
        await _medicines.updateMedicine(medicine);
      }
      if (medicine.alarmEnabled && !medicine.remindersPaused) {
        activeMedicines[medicine.id] = medicine;
      }
    }

    final DateTime dayStart = DateTime(now.year, now.month, now.day);
    final List<DoseLog> logs = await _doseHistory.getDoseLogs(
      userId,
      dayStart.subtract(const Duration(days: 1)),
      dayStart.add(const Duration(days: 1)).subtract(
            const Duration(microseconds: 1),
          ),
    );
    final Set<String> finalDoseIds = logs
        .where(
          (DoseLog log) =>
              log.status == DoseStatus.taken ||
              log.status == DoseStatus.skipped,
        )
        .map((DoseLog log) => log.doseId)
        .whereType<String>()
        .toSet();

    final List<DoseLog> activeSnoozes = logs.where((DoseLog log) {
      final DateTime? snoozedUntil = log.snoozedUntil;
      final Medicine? medicine = activeMedicines[log.medicineId];
      return log.status == DoseStatus.snoozed &&
          snoozedUntil != null &&
          snoozedUntil.isAfter(now) &&
          medicine != null &&
          medicine.isScheduleActiveAt(log.scheduledAt);
    }).toList(growable: false);
    final Set<String> activeSnoozeDoseIds = activeSnoozes
        .map(
          (DoseLog log) =>
              log.doseId ?? doseScheduleId(log.medicineId, log.scheduledAt),
        )
        .toSet();

    final List<MedicineSchedule> schedules = <MedicineSchedule>[];
    for (final Medicine medicine in activeMedicines.values) {
      final List<DateTime> dates =
          _futureDates(medicine, now).where((DateTime at) {
        final String id = _doseId(medicine.id, at);
        return !finalDoseIds.contains(id) && !activeSnoozeDoseIds.contains(id);
      }).toList(growable: false);
      schedules.add(
        MedicineSchedule(
          id: medicine.id,
          title: medicine.name,
          body: medicine.doseInstruction ?? medicine.strength,
          dates: dates,
          doseAmount: medicine.doseAmount,
          profileId: userId,
        ),
      );
    }
    // This removes stale alarms before rebuilding, so updates cannot duplicate
    // notifications and account changes cannot leave another user's reminders.
    await _scheduler.rescheduleAll(schedules);

    for (final DoseLog log in activeSnoozes) {
      final DateTime snoozedUntil = log.snoozedUntil!;
      final Medicine medicine = activeMedicines[log.medicineId]!;
      final String scheduleId =
          log.doseId ?? doseScheduleId(medicine.id, log.scheduledAt);
      await _scheduler.scheduleSnooze(
        request: DoseLogRequest(
          medicineId: medicine.id,
          scheduleId: scheduleId,
          profileId: userId,
          scheduledAt: log.scheduledAt,
          doseAmount: medicine.doseAmount,
          loggedBy: userId,
          notificationTitle: medicine.name,
          notificationBody: medicine.doseInstruction ?? medicine.strength,
        ),
        snoozedUntil: snoozedUntil,
      );
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _subscription?.cancel();
    _subscription = null;
    await _authSubscription?.cancel();
    _authSubscription = null;
  }
}

List<DateTime> _futureDates(Medicine medicine, DateTime now) {
  if (medicine.remindersPaused ||
      !medicine.alarmEnabled ||
      medicine.reminderTimes.isEmpty) {
    return const <DateTime>[];
  }
  final List<DateTime> dates = <DateTime>[];
  // Android limits each application to 500 concurrent alarms. Keep a modest
  // rolling window; this controller refreshes it whenever the app resumes.
  for (var offset = 0; offset < 30; offset++) {
    final DateTime day = DateTime(now.year, now.month, now.day + offset);
    if (!medicine.isScheduleActiveAt(day) ||
        !medicine.reminderDays.contains(day.weekday - 1)) {
      continue;
    }
    for (final String time in medicine.reminderTimes.toSet()) {
      final List<String> parts = time.split(':');
      if (parts.length != 2) continue;
      final int? hour = int.tryParse(parts[0]);
      final int? minute = int.tryParse(parts[1]);
      if (hour == null || minute == null || hour > 23 || minute > 59) continue;
      final DateTime at = DateTime(day.year, day.month, day.day, hour, minute);
      if (at.isAfter(now)) dates.add(at);
    }
  }
  return dates;
}

String _doseId(String medicineId, DateTime at) =>
    doseScheduleId(medicineId, at);
