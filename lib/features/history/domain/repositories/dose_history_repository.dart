import '../models/dose_log.dart';

abstract class DoseHistoryRepository {
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  );

  Stream<DoseLog?> watchDoseLog(String profileId, String doseId);

  /// Returns true only for the first successful taken log for this dose.
  Future<bool> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required String medicineStrength,
    required DateTime scheduledAt,
    DateTime? takenAt,
  });

  Future<void> snoozeDose({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required String medicineStrength,
    required DateTime scheduledAt,
    required DateTime snoozedUntil,
  });
}

abstract interface class UndoDoseHistoryRepository {
  Future<bool> undoDoseAsTaken({
    required String profileId,
    required String doseId,
  });
}
