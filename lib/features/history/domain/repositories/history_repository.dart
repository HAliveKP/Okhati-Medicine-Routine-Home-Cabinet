import 'package:okhati/features/history/domain/models/dose_log.dart';

abstract class HistoryRepository {
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  );

  Stream<DoseLog?> watchDoseLog(String profileId, String doseId);

  Future<void> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required DateTime scheduledAt,
  });
}
