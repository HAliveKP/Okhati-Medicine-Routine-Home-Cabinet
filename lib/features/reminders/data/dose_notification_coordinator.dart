import '../../../core/utils/clock.dart';

import '../domain/models/dose_log_request.dart';
import '../domain/repositories/dose_action_repository.dart';
import '../domain/repositories/notification_scheduler.dart';

/// Coordinates dose logging with notifications.
///
/// When a dose is marked taken or skipped, its single notification is
/// cancelled so it does not fire again. When schedules are refreshed, doses
/// already taken or skipped today are not re-notified (US15).
class DoseNotificationCoordinator {
  DoseNotificationCoordinator({
    required this.clock,
    required this.scheduler,
    required this.logs,
  });

  final Clock clock;
  final NotificationScheduler scheduler;
  final DoseActionRepository logs;

  /// Doses logged today, keyed by medicineId + local date.
  final Set<String> _loggedToday = <String>{};

  String _key(String medicineId, DateTime at) =>
      '${medicineId}_${at.year}_${at.month}_${at.day}';

  DateTime get _today =>
      DateTime(clock.now().year, clock.now().month, clock.now().day);

  /// Records a dose as taken and cancels its notification.
  Future<bool> recordTaken(DoseLogRequest request) async {
    final logged = await logs.recordTaken(request);
    if (logged) {
      _loggedToday.add(_key(request.medicineId, request.scheduledAt));
      await scheduler.cancelNotification(
        medicineId: request.medicineId,
        at: request.scheduledAt,
      );
    }
    return logged;
  }

  /// Records a dose as skipped and cancels its notification.
  Future<bool> recordSkipped(DoseLogRequest request) async {
    final logged = await logs.recordSkipped(request);
    if (logged) {
      _loggedToday.add(_key(request.medicineId, request.scheduledAt));
      await scheduler.cancelNotification(
        medicineId: request.medicineId,
        at: request.scheduledAt,
      );
    }
    return logged;
  }

  /// Returns true when the dose for [medicineId] at [at] is already logged today.
  bool isLoggedToday(String medicineId, DateTime at) {
    final day = DateTime(at.year, at.month, at.day);
    if (day != _today) return false;
    return _loggedToday.contains(_key(medicineId, at));
  }

  /// Reschedules all schedules, skipping doses already taken or skipped today.
  Future<void> rescheduleAll(List<MedicineSchedule> schedules) async {
    final filtered = <MedicineSchedule>[];
    for (final schedule in schedules) {
      final kept = <DateTime>[];
      for (final at in schedule.dates) {
        if (isLoggedToday(schedule.id, at)) continue;
        kept.add(at);
      }
      filtered.add(
        MedicineSchedule(
          id: schedule.id,
          title: schedule.title,
          body: schedule.body,
          dates: kept,
        ),
      );
    }
    await scheduler.rescheduleAll(filtered);
  }
}
