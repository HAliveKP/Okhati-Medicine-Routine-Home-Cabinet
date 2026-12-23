/// Data required to record one scheduled dose action.
class DoseLogRequest {
  const DoseLogRequest({
    required this.medicineId,
    required this.scheduleId,
    required this.profileId,
    required this.scheduledAt,
    required this.doseAmount,
    required this.loggedBy,
    this.takenAt,
    this.notificationTitle,
    this.notificationBody,
  });

  final String medicineId;
  final String scheduleId;
  final String profileId;
  final DateTime scheduledAt;
  final int doseAmount;
  final String loggedBy;
  final DateTime? takenAt;
  final String? notificationTitle;
  final String? notificationBody;
}

/// Stable daily dose document ID shared by Today and notification scheduling.
String doseScheduleId(String medicineId, DateTime at) =>
    '${at.year.toString().padLeft(4, '0')}'
    '${at.month.toString().padLeft(2, '0')}'
    '${at.day.toString().padLeft(2, '0')}_$medicineId'
    '_${at.hour.toString().padLeft(2, '0')}'
    '${at.minute.toString().padLeft(2, '0')}';
