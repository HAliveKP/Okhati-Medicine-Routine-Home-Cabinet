import 'package:okhati/features/history/data/datasources/history_remote_datasource.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/repositories/dose_history_repository.dart';

class HistoryRepositoryImpl implements DoseHistoryRepository {
  final HistoryRemoteDatasource datasource;

  HistoryRepositoryImpl({required this.datasource});

  @override
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  ) {
    return datasource.getDoseLogs(profileId, startDate, endDate);
  }

  @override
  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) {
    return datasource.watchDoseLog(profileId, doseId);
  }

  @override
  Future<void> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required DateTime scheduledAt,
  }) {
    return datasource.markDoseAsTaken(
      profileId: profileId,
      doseId: doseId,
      medicineId: medicineId,
      medicineName: medicineName,
      scheduledAt: scheduledAt,
    );
  }
}
