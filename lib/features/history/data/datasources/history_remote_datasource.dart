import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../family/data/routine_paths.dart';
import '../../../family/domain/models/managed_profile.dart';

import '../../domain/models/dose_log.dart';
import '../../../medicine/domain/models/medicine_status.dart';
import '../../../../core/utils/clock.dart';

class HistoryRemoteDatasource {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  final ManagedProfile? profile;

  HistoryRemoteDatasource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.profile,
  })  : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  String? get _uid => auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _logs(String uid) =>
      RoutinePaths(firestore, profile).root(uid).collection('doseLogs');

  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  ) async {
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
    if (uid == null || profileId != (profile?.id ?? uid)) {
      throw StateError('Sign in to record a dose.');
    }
    final logRef = _logs(uid).doc(_documentId(doseId));
    final medicineRef = RoutinePaths(firestore, profile)
        .root(uid)
        .collection('medicines')
        .doc(medicineId);
    return firestore.runTransaction<bool>((transaction) async {
      final existingLog = await transaction.get(logRef);
      final existingStatus = existingLog.data()?['status'];
      if (existingStatus == 'taken' || existingStatus == 'skipped') {
        return false;
      }
      final medicineSnapshot = await transaction.get(medicineRef);
      final medicine = medicineSnapshot.data();
      if (!medicineSnapshot.exists || medicine == null) {
        throw StateError('Medicine no longer exists.');
      }
      final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
      final doseAmount = (medicine['doseAmount'] as num?)?.toInt() ?? 1;
      if (quantity < doseAmount) {
        throw StateError('Not enough stock to record this dose.');
      }
      final nextQuantity = quantity - doseAmount;
      final expiryValue = medicine['expiryDate'];
      final expiryDate =
          expiryValue is Timestamp ? expiryValue.toDate() : DateTime.now();
      transaction.update(medicineRef, {
        'quantity': nextQuantity,
        'status': statusFor(
          quantity: nextQuantity,
          expiryDate: expiryDate,
          now: const RealClock().now(),
          alertAt: (medicine['alertAt'] as num?)?.toInt() ?? 10,
        ).name,
      });
      final actualTime = takenAt ?? DateTime.now();

      transaction.set(
        logRef,
        {
          'profileId': profileId,
          'loggedBy': uid,
          'medicineId': medicineId,
          'medicineName': medicineName,
          'medicineStrength': medicineStrength,
          'doseId': doseId,
          'scheduledAt': Timestamp.fromDate(scheduledAt),
          'status': 'taken',
          'loggedAt': FieldValue.serverTimestamp(),
          'takenAt': Timestamp.fromDate(actualTime),
          'actualAt': Timestamp.fromDate(actualTime),
          'snoozedUntil': FieldValue.delete(),
        },
        SetOptions(merge: true),
      );
      return true;
    });
  }

  Future<bool> undoDoseAsTaken({
    required String profileId,
    required String doseId,
  }) async {
    final uid = _uid;
    if (uid == null || profileId != (profile?.id ?? uid)) {
      throw StateError('Sign in to undo a dose.');
    }
    final user = RoutinePaths(firestore, profile).root(uid);
    final logRef = _logs(uid).doc(_documentId(doseId));
    return firestore.runTransaction<bool>((transaction) async {
      final logSnapshot = await transaction.get(logRef);
      final log = logSnapshot.data();
      if (log?['status'] != 'taken') return false;
      final medicineId = log?['medicineId'] as String?;
      if (medicineId == null) throw StateError('Dose has no medicine id.');
      final medicineRef = user.collection('medicines').doc(medicineId);
      final medicineSnapshot = await transaction.get(medicineRef);
      final medicine = medicineSnapshot.data();
      if (!medicineSnapshot.exists || medicine == null) {
        throw StateError('Medicine no longer exists.');
      }
      final before = (medicine['quantity'] as num?)?.toInt() ?? 0;
      final amount = (log?['doseAmount'] as num?)?.toInt() ??
          (medicine['doseAmount'] as num?)?.toInt() ??
          1;
      final after = before + amount;
      final expiryRaw = medicine['expiryDate'];
      final expiry =
          expiryRaw is Timestamp ? expiryRaw.toDate() : DateTime.now();
      transaction.update(medicineRef, {
        'quantity': after,
        'status': statusFor(
          quantity: after,
          expiryDate: expiry,
          now: const RealClock().now(),
          alertAt: (medicine['alertAt'] as num?)?.toInt() ?? 10,
        ).name,
      });
      final auditRef = medicineRef.collection('inventoryEvents').doc();
      transaction.set(auditRef, {
        'action': 'dose_undo',
        'delta': amount,
        'before': before,
        'after': after,
        'recordedAt': FieldValue.serverTimestamp(),
      });
      transaction.delete(logRef);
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
    if (uid == null || profileId != (profile?.id ?? uid)) {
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
          'loggedBy': uid,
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
