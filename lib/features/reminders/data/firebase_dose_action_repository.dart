import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/models/dose_log_request.dart';
import '../domain/repositories/dose_action_repository.dart';

/// Persists notification actions to the same Firestore records used by Today
/// and decrements stock exactly once for a taken dose.
class FirebaseDoseActionRepository implements DoseActionRepository {
  FirebaseDoseActionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  @override
  Future<bool> recordTaken(DoseLogRequest request) =>
      _record(request, status: 'taken', decrementStock: true);

  @override
  Future<bool> recordSkipped(DoseLogRequest request) =>
      _record(request, status: 'skipped', decrementStock: false);

  @override
  Future<bool> undoTaken(DoseLogRequest request) async {
    final uid = auth.currentUser?.uid;
    if (uid == null || uid != request.profileId) {
      throw StateError('Sign in to undo a dose action.');
    }
    final user = firestore.collection('users').doc(uid);
    final medicineRef = user.collection('medicines').doc(request.medicineId);
    final logRef = user
        .collection('doseLogs')
        .doc(Uri.encodeComponent(request.scheduleId));

    return firestore.runTransaction<bool>((transaction) async {
      final logSnapshot = await transaction.get(logRef);
      if (logSnapshot.data()?['status'] != 'taken') return false;
      final medicineSnapshot = await transaction.get(medicineRef);
      final medicine = medicineSnapshot.data();
      if (!medicineSnapshot.exists || medicine == null) {
        throw StateError('Medicine no longer exists.');
      }
      final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
      final int restoredAmount =
          (logSnapshot.data()?['doseAmount'] as num?)?.toInt() ??
              request.doseAmount;
      transaction.update(medicineRef, <String, Object?>{
        'quantity': quantity + restoredAmount,
      });
      transaction.delete(logRef);
      return true;
    });
  }

  Future<bool> _record(
    DoseLogRequest request, {
    required String status,
    required bool decrementStock,
  }) async {
    final uid = auth.currentUser?.uid;
    if (uid == null || uid != request.profileId) {
      throw StateError('Sign in to record a dose action.');
    }

    final user = firestore.collection('users').doc(uid);
    final medicineRef = user.collection('medicines').doc(request.medicineId);
    final logRef = user
        .collection('doseLogs')
        .doc(Uri.encodeComponent(request.scheduleId));

    try {
      return await firestore.runTransaction<bool>((transaction) async {
        final logSnapshot = await transaction.get(logRef);
        if (_isFinalStatus(logSnapshot.data()?['status'])) return false;

        final medicineSnapshot = await transaction.get(medicineRef);
        final medicine = medicineSnapshot.data();
        if (!medicineSnapshot.exists || medicine == null) {
          throw StateError('Medicine no longer exists.');
        }

        final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
        if (decrementStock && quantity < request.doseAmount) {
          throw StateError('Not enough stock to record this dose.');
        }
        if (decrementStock) {
          transaction.update(medicineRef, <String, Object?>{
            'quantity': quantity - request.doseAmount,
          });
        }

        final now = FieldValue.serverTimestamp();
        transaction.set(logRef, _logData(request, status, now, medicine));
        return true;
      });
    } on FirebaseException catch (error) {
      if (!_isNetworkFailure(error.code)) rethrow;
      return _queueOffline(
        request: request,
        medicineRef: medicineRef,
        logRef: logRef,
        status: status,
        decrementStock: decrementStock,
      );
    }
  }

  Future<bool> _queueOffline({
    required DoseLogRequest request,
    required DocumentReference<Map<String, dynamic>> medicineRef,
    required DocumentReference<Map<String, dynamic>> logRef,
    required String status,
    required bool decrementStock,
  }) async {
    final logSnapshot =
        await logRef.get(const GetOptions(source: Source.cache));
    if (_isFinalStatus(logSnapshot.data()?['status'])) return false;
    final medicineSnapshot = await medicineRef.get(
      const GetOptions(source: Source.cache),
    );
    final medicine = medicineSnapshot.data();
    if (!medicineSnapshot.exists || medicine == null) {
      throw StateError('Medicine must be available offline to log this dose.');
    }
    final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
    if (decrementStock && quantity < request.doseAmount) {
      throw StateError('Not enough cached stock to record this dose.');
    }

    final batch = firestore.batch();
    if (decrementStock) {
      batch.update(medicineRef, <String, Object?>{
        'quantity': FieldValue.increment(-request.doseAmount),
      });
    }
    batch.set(
        logRef,
        _logData(
          request,
          status,
          FieldValue.serverTimestamp(),
          medicine,
        ),
        SetOptions(merge: true));
    await batch.commit();
    return true;
  }

  Map<String, Object?> _logData(
    DoseLogRequest request,
    String status,
    Object loggedAt,
    Map<String, dynamic> medicine,
  ) =>
      <String, Object?>{
        'profileId': request.profileId,
        'medicineId': request.medicineId,
        'medicineName': medicine['name'] as String? ?? 'Unknown Medicine',
        'medicineStrength': medicine['strength'] as String? ?? '',
        'doseId': request.scheduleId,
        'scheduledAt': Timestamp.fromDate(request.scheduledAt),
        'status': status,
        'loggedAt': loggedAt,
        'loggedBy': request.loggedBy,
        'doseAmount': request.doseAmount,
        if (status == 'taken') 'takenAt': loggedAt,
      };

  bool _isFinalStatus(Object? status) =>
      status == 'taken' || status == 'skipped';

  bool _isNetworkFailure(String code) =>
      code == 'unavailable' ||
      code == 'deadline-exceeded' ||
      code == 'network-request-failed';
}
