import '../domain/models/dose_log_request.dart';
import '../domain/repositories/dose_action_repository.dart';
import '../domain/repositories/notification_scheduler.dart';

/// Application-side handler shared by the notification callback and UI.
///
/// When a dose is marked taken or skipped, its single notification is
/// cancelled so it does not fire again (US15).
class ReminderActionHandler {
  const ReminderActionHandler(this.repository, this.scheduler);

  final DoseActionRepository repository;
  final NotificationScheduler scheduler;

  Future<bool> handle(
      {required String action, required String? payload}) async {
    if (payload == null || payload.isEmpty) return false;
    final DoseLogRequest request = decodeDoseRequest(payload);
    final bool logged = action == 'taken'
        ? await repository.recordTaken(request)
        : await repository.recordSkipped(request);
    if (logged) {
      await scheduler.cancelNotification(
        medicineId: request.medicineId,
        at: request.scheduledAt,
      );
    }
    return logged;
  }
}

/// Payload is a URI-like, delimiter-safe representation to avoid an extra JSON
/// dependency in this prototype. Production notification payloads should be
/// versioned JSON and validated before use.
DoseLogRequest decodeDoseRequest(String payload) {
  final List<String> parts = payload.split('|');
  if (parts.length != 6) throw FormatException('Invalid reminder payload');
  return DoseLogRequest(
    medicineId: parts[0],
    scheduleId: parts[1],
    profileId: parts[2],
    scheduledAt: DateTime.parse(parts[3]),
    doseAmount: int.parse(parts[4]),
    loggedBy: parts[5],
  );
}

String encodeDoseRequest(DoseLogRequest request) => <String>[
      request.medicineId,
      request.scheduleId,
      request.profileId,
      request.scheduledAt.toIso8601String(),
      request.doseAmount.toString(),
      request.loggedBy,
    ].join('|');
