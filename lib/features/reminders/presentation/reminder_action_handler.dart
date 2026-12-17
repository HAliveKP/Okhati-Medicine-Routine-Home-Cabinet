import '../../../core/utils/clock.dart';
import '../domain/models/dose_log_request.dart';
import '../domain/repositories/dose_action_repository.dart';
import '../domain/repositories/notification_scheduler.dart';

/// Application-side handler shared by the notification callback and UI.
///
/// Applies notification actions to the canonical dose log and reminder.
class ReminderActionHandler {
  const ReminderActionHandler(
    this.repository,
    this.scheduler, {
    this.clock = const RealClock(),
  });

  final DoseActionRepository repository;
  final NotificationScheduler scheduler;
  final Clock clock;

  Future<bool> handle(
      {required String action, required String? payload}) async {
    if (payload == null || payload.isEmpty) return false;
    final DoseLogRequest request = decodeDoseRequest(payload);
    if (action == 'taken' || action == 'skip') {
      final bool logged = action == 'taken'
          ? await repository.recordTaken(request)
          : await repository.recordSkipped(request);
      // Even a repeated tap means the dose is already final. Remove the
      // pending OS notification, while keeping failures retryable.
      await scheduler.cancelNotification(
        medicineId: request.medicineId,
        at: request.scheduledAt,
      );
      return logged;
    }

    final int? minutes = _snoozeMinutes(action);
    if (minutes == null) return false;
    final DateTime snoozedUntil = clock.now().add(Duration(minutes: minutes));
    final bool saved = await repository.recordSnoozed(
      request,
      snoozedUntil: snoozedUntil,
    );
    if (!saved) {
      await scheduler.cancelNotification(
        medicineId: request.medicineId,
        at: request.scheduledAt,
      );
      return false;
    }
    await scheduler.scheduleSnooze(
      request: request,
      snoozedUntil: snoozedUntil,
    );
    return true;
  }
}

int? _snoozeMinutes(String action) => switch (action) {
      'snooze_5' => 5,
      'snooze_10' => 10,
      'snooze_15' => 15,
      _ => null,
    };

/// Payload is a URI-like, delimiter-safe representation to avoid an extra JSON
/// dependency in this prototype. Production notification payloads should be
/// versioned JSON and validated before use.
DoseLogRequest decodeDoseRequest(String payload) {
  final List<String> parts = payload.split('|');
  if (parts.length != 6 && parts.length != 8) {
    throw FormatException('Invalid reminder payload');
  }
  return DoseLogRequest(
    medicineId: Uri.decodeComponent(parts[0]),
    scheduleId: Uri.decodeComponent(parts[1]),
    profileId: Uri.decodeComponent(parts[2]),
    scheduledAt: DateTime.parse(parts[3]),
    doseAmount: int.parse(parts[4]),
    loggedBy: Uri.decodeComponent(parts[5]),
    notificationTitle:
        parts.length == 8 ? Uri.decodeComponent(parts[6]) : null,
    notificationBody:
        parts.length == 8 ? Uri.decodeComponent(parts[7]) : null,
  );
}

String encodeDoseRequest(DoseLogRequest request) => <String>[
      Uri.encodeComponent(request.medicineId),
      Uri.encodeComponent(request.scheduleId),
      Uri.encodeComponent(request.profileId),
      request.scheduledAt.toIso8601String(),
      request.doseAmount.toString(),
      Uri.encodeComponent(request.loggedBy),
      Uri.encodeComponent(request.notificationTitle ?? ''),
      Uri.encodeComponent(request.notificationBody ?? ''),
    ].join('|');
