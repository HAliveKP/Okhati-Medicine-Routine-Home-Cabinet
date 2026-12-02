import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';

class HistoryRemoteDatasource {
  final FirebaseFirestore firestore;

  HistoryRemoteDatasource({FirebaseFirestore? firestore})
      : firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<DoseLog>> getDoseLogs(String profileId, DateTime startDate, DateTime endDate) async {
    try {
      final snapshot = await firestore
          .collection('doseLogs')
          .where('profileId', isEqualTo: profileId)
          .where('scheduledAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('scheduledAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      return snapshot.docs.map((doc) => DoseLog.fromFirestore(doc)).toList();
    } catch (e) {
      // Fallback or handle offline cache when offline query fails or cache is used
      try {
        final cacheSnapshot = await firestore
            .collection('doseLogs')
            .where('profileId', isEqualTo: profileId)
            .get(const GetOptions(source: Source.cache));

        final logs = cacheSnapshot.docs.map((doc) => DoseLog.fromFirestore(doc)).toList();
        return logs.where((log) {
          return log.scheduledAt.isAfter(startDate.subtract(const Duration(seconds: 1))) &&
                 log.scheduledAt.isBefore(endDate.add(const Duration(seconds: 1)));
        }).toList();
      } catch (_) {
        return [];
      }
    }
  }

  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) {
    return firestore
        .collection('doseLogs')
        .where('doseId', isEqualTo: doseId)
        .snapshots()
        .map((snapshot) {
      final matchingLogs = snapshot.docs
          .where((document) => document.data()['profileId'] == profileId)
          .toList();
      if (matchingLogs.isEmpty) return null;

      final takenLogs = matchingLogs
          .where((document) => document.data()['status'] == 'taken')
          .toList();
      return DoseLog.fromFirestore(
        takenLogs.isNotEmpty ? takenLogs.first : matchingLogs.first,
      );
    });
  }

  Future<void> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required DateTime scheduledAt,
  }) async {
    final logs = firestore.collection('doseLogs');
    final matchingLogs = (await logs.where('doseId', isEqualTo: doseId).get())
        .docs
        .where((document) => document.data()['profileId'] == profileId)
        .toList();
    final takenLogs = matchingLogs
        .where((document) => document.data()['status'] == 'taken')
        .toList();
    final logRef = matchingLogs.isEmpty
        ? logs.doc(Uri.encodeComponent('$profileId:$doseId'))
        : takenLogs.isNotEmpty
            ? takenLogs.first.reference
            : matchingLogs.first.reference;

    await firestore.runTransaction<void>((transaction) async {
      final existingLog = await transaction.get(logRef);
      if (existingLog.data()?['status'] == 'taken') return;

      transaction.set(
        logRef,
        {
          'profileId': profileId,
          'medicineId': medicineId,
          'medicineName': medicineName,
          'doseId': doseId,
          'scheduledAt': Timestamp.fromDate(scheduledAt),
          'status': 'taken',
          'loggedAt': FieldValue.serverTimestamp(),
          'takenAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }
}
