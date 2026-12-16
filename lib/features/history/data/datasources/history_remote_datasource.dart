import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/models/dose_log.dart';
import '../../../medicine/domain/models/medicine_status.dart';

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
  }) async {
    final uid = _uid;
    if (uid == null || profileId != uid) {
      throw StateError('Sign in to record a dose.');
    }
    final logRef = _logs(uid).doc(_documentId(doseId));
    final medicineRef = firestore
        .collection('users')
        .doc(uid)
        .collection('medicines')
        .doc(medicineId);
    final auditRef = medicineRef.collection('inventoryEvents').doc();
    return firestore.runTransaction<bool>((transaction) async {
      final existingLog = await transaction.get(logRef);
      final medicineSnapshot = await transaction.get(medicineRef);
      if (existingLog.data()?['status'] == 'taken') return false;
      final medicine = medicineSnapshot.data();
      if (!medicineSnapshot.exists || medicine == null)
        throw StateError('Medicine no longer exists.');
      final before = (medicine['quantity'] as num?)?.toInt() ?? 0;
      final amount = (medicine['doseAmount'] as num?)?.toInt() ?? 1;
      if (before < amount)
        throw StateError('Not enough stock to record this dose.');
      final after = before - amount;
      final expiry =
          (medicine['expiryDate'] as Timestamp?)?.toDate() ?? DateTime(1970);
      final threshold = (medicine['alertAt'] as num?)?.toInt() ?? 10;
      transaction.update(medicineRef, {
        'quantity': after,
        'status': statusFor(
                quantity: after,
                expiryDate: expiry,
                now: DateTime.now(),
                alertAt: threshold)
            .name
      });
      transaction.set(auditRef, {
        'action': 'dose_taken',
        'delta': -amount,
        'before': before,
        'after': after,
        'doseId': doseId,
        'recordedAt': FieldValue.serverTimestamp()
      });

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
          'doseAmount': amount,
          'undoUntil': Timestamp.fromDate(
              DateTime.now().add(const Duration(seconds: 10))),
          'loggedAt': FieldValue.serverTimestamp(),
          'takenAt': FieldValue.serverTimestamp(),
          'snoozedUntil': FieldValue.delete(),
        },
        SetOptions(merge: true),
      );
      return true;
    });
  }

  Future<bool> undoDoseAsTaken(
      {required String profileId, required String doseId}) async {
    final uid = _uid;
    if (uid == null || uid != profileId)
      throw StateError('Sign in to undo a dose.');
    final logRef = _logs(uid).doc(_documentId(doseId));
    return firestore.runTransaction<bool>((transaction) async {
      final logSnapshot = await transaction.get(logRef);
      final log = logSnapshot.data();
      final until = log?['undoUntil'];
      if (log?['status'] != 'taken' ||
          until is! Timestamp ||
          !until.toDate().isAfter(DateTime.now())) return false;
      final medicineId = log?['medicineId'] as String?;
      if (medicineId == null) return false;
      final medicineRef = firestore
          .collection('users')
          .doc(uid)
          .collection('medicines')
          .doc(medicineId);
      final medicineSnapshot = await transaction.get(medicineRef);
      final medicine = medicineSnapshot.data();
      if (!medicineSnapshot.exists || medicine == null)
        throw StateError('Medicine no longer exists.');
      final before = (medicine['quantity'] as num?)?.toInt() ?? 0;
      final amount = (log?['doseAmount'] as num?)?.toInt() ?? 1;
      final after = before + amount;
      final expiry =
          (medicine['expiryDate'] as Timestamp?)?.toDate() ?? DateTime(1970);
      final threshold = (medicine['alertAt'] as num?)?.toInt() ?? 10;
      transaction.update(medicineRef, {
        'quantity': after,
        'status': statusFor(
                quantity: after,
                expiryDate: expiry,
                now: DateTime.now(),
                alertAt: threshold)
            .name
      });
      final auditRef = medicineRef.collection('inventoryEvents').doc();
      transaction.set(auditRef, {
        'action': 'dose_undo',
        'delta': amount,
        'before': before,
        'after': after,
        'doseId': doseId,
        'recordedAt': FieldValue.serverTimestamp()
      });
      transaction.update(logRef, {
        'status': 'undone',
        'undoneAt': FieldValue.serverTimestamp(),
        'undoUntil': FieldValue.delete()
      });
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
