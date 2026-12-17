import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/models/dose_log.dart';

class HistoryRemoteDatasource {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  HistoryRemoteDatasource({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  String? get _uid => auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _logs(String uid) =>
      firestore.collection('users').doc(uid).collection('doseLogs');

  Future<List<DoseLog>> getDoseLogs(
      String profileId, DateTime startDate, DateTime endDate) async {
    final uid = _uid;
    if (uid == null) return const <DoseLog>[];
    final snapshot = await _logs(uid)
        .where(
          'scheduledAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        )
        .where('scheduledAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .get();
    return snapshot.docs
        .map(DoseLog.fromFirestore)
        .where((log) => log.profileId == profileId)
        .toList(growable: false);
  }

  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) {
    final uid = _uid;
    if (uid == null) return Stream<DoseLog?>.value(null);
    return _logs(uid).doc(_documentId(doseId)).snapshots().map((document) {
      if (!document.exists || document.data()?['profileId'] != profileId) {
        return null;
      }
      return DoseLog.fromFirestore(document);
    });
  }

  Future<bool> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required String medicineStrength,
    required DateTime scheduledAt,
    DateTime? takenAt,
  }) async {
    final uid = _uid;
    if (uid == null || profileId != uid) {
      throw StateError('Sign in to record a dose.');
    }
    final logRef = _logs(uid).doc(_documentId(doseId));
    return firestore.runTransaction<bool>((transaction) async {
      final existingLog = await transaction.get(logRef);
      if (existingLog.data()?['status'] == 'taken') return false;

      transaction.set(
        logRef,
        {
          'profileId': profileId,
          'medicineId': medicineId,
          'medicineName': medicineName,
          'medicineStrength': medicineStrength,
          'doseId': doseId,
          'scheduledAt': Timestamp.fromDate(scheduledAt),
          'status': 'taken',
          'loggedAt': FieldValue.serverTimestamp(),
          'takenAt': takenAt != null
              ? Timestamp.fromDate(takenAt)
              : FieldValue.serverTimestamp(),
          'snoozedUntil': FieldValue.delete(),
        },
        SetOptions(merge: true),
      );
      return true;
    });
  }

  Future<void> snoozeDose({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required String medicineStrength,
    required DateTime scheduledAt,
    required DateTime snoozedUntil,
  }) async {
    final uid = _uid;
    if (uid == null || profileId != uid) {
      throw StateError('Sign in to update a dose reminder.');
    }
    final logRef = _logs(uid).doc(_documentId(doseId));
    await firestore.runTransaction<void>((transaction) async {
      final existingLog = await transaction.get(logRef);
      if (existingLog.data()?['status'] == 'taken') return;
      transaction.set(
        logRef,
        {
          'profileId': profileId,
          'medicineId': medicineId,
          'medicineName': medicineName,
          'medicineStrength': medicineStrength,
          'doseId': doseId,
          'scheduledAt': Timestamp.fromDate(scheduledAt),
          'status': 'snoozed',
          'snoozedUntil': Timestamp.fromDate(snoozedUntil),
        },
        SetOptions(merge: true),
      );
    });
  }

  String _documentId(String doseId) => Uri.encodeComponent(doseId);
}
