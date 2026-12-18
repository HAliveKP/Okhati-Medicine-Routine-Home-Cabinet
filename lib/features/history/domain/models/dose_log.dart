import 'package:cloud_firestore/cloud_firestore.dart';

enum DoseStatus { taken, missed, skipped, snoozed }

class DoseLog {
  final String id;
  final String profileId;
  final String medicineId;
  final String medicineName;
  final String medicineStrength;
  final String? doseId;
  final DateTime scheduledAt;
  final DoseStatus status;
  final DateTime? loggedAt;
  final DateTime? takenAt;
  final DateTime? actualAt;
  final DateTime? snoozedUntil;

  const DoseLog({
    required this.id,
    required this.profileId,
    required this.medicineId,
    required this.medicineName,
    this.medicineStrength = '',
    required this.scheduledAt,
    required this.status,
    this.doseId,
    this.loggedAt,
    this.takenAt,
    this.actualAt,
    this.snoozedUntil,
  });

  factory DoseLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return DoseLog(
      id: doc.id,
      profileId: data['profileId'] as String? ?? '',
      medicineId: data['medicineId'] as String? ?? '',
      medicineName: data['medicineName'] as String? ?? 'Unknown Medicine',
      medicineStrength: data['medicineStrength'] as String? ?? '',
      doseId: data['doseId'] as String?,
      scheduledAt: _parseDateTime(data['scheduledAt']) ?? DateTime.now(),
      status: _parseStatus(data['status'] as String? ?? 'missed'),
      loggedAt: _parseDateTime(data['loggedAt']),
      takenAt: _parseDateTime(data['takenAt']),
      actualAt:
          _parseDateTime(data['actualAt']) ?? _parseDateTime(data['takenAt']),
      snoozedUntil: _parseDateTime(data['snoozedUntil']),
    );
  }

  factory DoseLog.fromMap(Map<String, dynamic> map, String id) {
    return DoseLog(
      id: id,
      profileId: map['profileId'] as String? ?? '',
      medicineId: map['medicineId'] as String? ?? '',
      medicineName: map['medicineName'] as String? ?? 'Unknown Medicine',
      medicineStrength: map['medicineStrength'] as String? ?? '',
      doseId: map['doseId'] as String?,
      scheduledAt: _parseDateTime(map['scheduledAt']) ?? DateTime.now(),
      status: _parseStatus(map['status'] as String? ?? 'missed'),
      loggedAt: _parseDateTime(map['loggedAt']),
      takenAt: _parseDateTime(map['takenAt']),
      actualAt:
          _parseDateTime(map['actualAt']) ?? _parseDateTime(map['takenAt']),
      snoozedUntil: _parseDateTime(map['snoozedUntil']),
    );
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static DoseStatus _parseStatus(String statusStr) {
    switch (statusStr.toLowerCase()) {
      case 'taken':
        return DoseStatus.taken;
      case 'skipped':
        return DoseStatus.skipped;
      case 'missed':
        return DoseStatus.missed;
      case 'snoozed':
        return DoseStatus.snoozed;
      default:
        return DoseStatus.missed;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'profileId': profileId,
      'medicineId': medicineId,
      'medicineName': medicineName,
      'medicineStrength': medicineStrength,
      'doseId': doseId,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'status': status.name,
      'loggedAt': loggedAt != null ? Timestamp.fromDate(loggedAt!) : null,
      'takenAt': takenAt != null ? Timestamp.fromDate(takenAt!) : null,
      'actualAt': actualAt != null ? Timestamp.fromDate(actualAt!) : null,
      'snoozedUntil':
          snoozedUntil != null ? Timestamp.fromDate(snoozedUntil!) : null,
    };
  }
}

double calculateAdherence(List<DoseLog> logs) {
  if (logs.isEmpty) return 0.0;
  final takenCount = logs.where((log) => log.status == DoseStatus.taken).length;
  return (takenCount / logs.length) * 100;
}

List<DoseLog> filterDoseLogsByRange(
  List<DoseLog> logs,
  DateTime startDate,
  DateTime endDate,
) {
  final start = DateTime(startDate.year, startDate.month, startDate.day);
  final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
  return logs.where((log) {
    return log.scheduledAt
            .isAfter(start.subtract(const Duration(seconds: 1))) &&
        log.scheduledAt.isBefore(end.add(const Duration(seconds: 1)));
  }).toList();
}
