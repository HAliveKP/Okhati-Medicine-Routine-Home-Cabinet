import '../domain/models/dose_log_request.dart';
import '../domain/repositories/dose_action_repository.dart';

/// Prototype implementation of the atomic log-and-stock operation.
/// Replace with a Firestore transaction adapter when Firebase is configured.
class InMemoryDoseActionRepository implements DoseActionRepository {
  InMemoryDoseActionRepository({Map<String, int>? quantities})
      : quantities = quantities ?? <String, int>{};

  final Map<String, int> quantities;
  final Map<String, Map<String, Object?>> doseLogs =
      <String, Map<String, Object?>>{};

  @override
  Future<bool> recordTaken(DoseLogRequest request) async {
    final String key = _key(request);
    if (_isFinal(key)) return false;
    final int current = quantities[request.medicineId] ?? 0;
    if (current < request.doseAmount) {
      throw StateError('Not enough stock to record this dose.');
    }
    // Both mutations happen only after all validation/computation succeeded.
    doseLogs[key] = _entry(request, 'taken');
    quantities[request.medicineId] = current - request.doseAmount;
    return true;
  }

  @override
  Future<bool> recordSkipped(DoseLogRequest request) async {
    final String key = _key(request);
    if (_isFinal(key)) return false;
    doseLogs[key] = _entry(request, 'skipped');
    return true;
  }

  @override
  Future<bool> recordSnoozed(
    DoseLogRequest request, {
    required DateTime snoozedUntil,
  }) async {
    final String key = _key(request);
    final Map<String, Object?>? existing = doseLogs[key];
    if (existing?['status'] == 'taken' || existing?['status'] == 'skipped') {
      return false;
    }
    doseLogs[key] = <String, Object?>{
      ..._entry(request, 'snoozed'),
      'snoozedUntil': snoozedUntil,
    };
    return true;
  }

  @override
  Future<bool> undoTaken(DoseLogRequest request) async {
    final String key = _key(request);
    final Map<String, Object?>? log = doseLogs[key];
    if (log == null || log['status'] != 'taken') return false;
    doseLogs.remove(key);
    quantities[request.medicineId] =
        (quantities[request.medicineId] ?? 0) + request.doseAmount;
    return true;
  }

  String _key(DoseLogRequest request) =>
      '${request.profileId}_${request.scheduleId}_${request.scheduledAt.toUtc().microsecondsSinceEpoch}';

  bool _isFinal(String key) {
    final String? status = doseLogs[key]?['status'] as String?;
    return status == 'taken' || status == 'skipped';
  }

  Map<String, Object?> _entry(DoseLogRequest request, String status) =>
      <String, Object?>{
        'medicineId': request.medicineId,
        'scheduleId': request.scheduleId,
        'profileId': request.profileId,
        'scheduledAt': request.scheduledAt,
        'doseAmount': request.doseAmount,
        if (status == 'taken')
          'actualAt': request.takenAt ?? DateTime.now(),
        'status': status,
        'loggedAt': DateTime.now(),
        'loggedBy': request.loggedBy,
        if (status == 'taken') 'takenAt': request.takenAt ?? DateTime.now(),
      };
}
