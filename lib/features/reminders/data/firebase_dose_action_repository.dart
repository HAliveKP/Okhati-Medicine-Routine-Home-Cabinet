import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/utils/clock.dart';
import '../../family/data/routine_paths.dart';
import '../../family/domain/models/managed_profile.dart';
import '../../medicine/domain/models/medicine_status.dart';
import '../domain/models/dose_log_request.dart';
import '../domain/repositories/dose_action_repository.dart';

/// Persists notification actions to the same Firestore records used by Today
/// and decrements stock exactly once for a taken dose.
class FirebaseDoseActionRepository implements DoseActionRepository {
  FirebaseDoseActionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.clock = const RealClock(),
    this.profile,
  })  : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final Clock clock;
  final ManagedProfile? profile;

  Future<void> _appendInventoryEvent({
    required Transaction transaction,
    required DocumentReference<Map<String, dynamic>> medicineRef,
    required String action,
    required int delta,
    required int before,
    required int after,
  }) async {
    final auditRef = medicineRef.collection('inventoryEvents').doc();
    transaction.set(auditRef, <String, Object?>{
      'loggedBy': auth.currentUser?.uid,
      'action': action,
      'delta': delta,
      'before': before,
      'after': after,
      'recordedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<bool> recordTaken(DoseLogRequest request) =>
      _record(request, status: 'taken', decrementStock: true);

  @override
  Future<bool> recordSkipped(DoseLogRequest request) =>
      _record(request, status: 'skipped', decrementStock: false);

  @override
  Future<bool> recordSnoozed(
    DoseLogRequest request, {
    required DateTime snoozedUntil,
  }) =>
      _record(
        request,
        status: 'snoozed',
        decrementStock: false,
        snoozedUntil: snoozedUntil,
      );

  Future<String?> _resolveUserId() async {
    final String? current = auth.currentUser?.uid;
    if (current != null) return current;
    try {
      final User? restored = await auth
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 2));
      return restored?.uid;
    } catch (_) {
      return auth.currentUser?.uid;
    }
  }

  @override
  Future<bool> undoTaken(DoseLogRequest request) async {
    final uid = auth.currentUser?.uid;
    if (uid == null || (profile?.id ?? uid) != request.profileId) {
      throw StateError('Sign in to undo a dose action.');
    }
    final user = RoutinePaths(firestore, profile).root(uid);
    final medicineRef = user.collection('medicines').doc(request.medicineId);
    final logRef = user
        .collection('doseLogs')
        .doc(Uri.encodeComponent(request.scheduleId));

    try {
      return await firestore.runTransaction<bool>((transaction) async {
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
        final int updatedQuantity = quantity + restoredAmount;
        transaction.update(medicineRef, <String, Object?>{
          'quantity': updatedQuantity,
          'status': _statusFor(updatedQuantity, medicine).name,
        });
        await _appendInventoryEvent(
          transaction: transaction,
          medicineRef: medicineRef,
          action: 'dose_undo',
          delta: restoredAmount,
          before: quantity,
          after: updatedQuantity,
        );
        transaction.delete(logRef);
        return true;
      });
    } on FirebaseException catch (error) {
      if (!_isNetworkFailure(error.code)) rethrow;
      return _undoOffline(
        request: request,
        medicineRef: medicineRef,
        logRef: logRef,
      );
    }
  }

  Future<bool> _undoOffline({
    required DoseLogRequest request,
    required DocumentReference<Map<String, dynamic>> medicineRef,
    required DocumentReference<Map<String, dynamic>> logRef,
  }) async {
    final logSnapshot =
        await logRef.get(const GetOptions(source: Source.cache));
    if (logSnapshot.data()?['status'] != 'taken') return false;
    final medicineSnapshot = await medicineRef.get(
      const GetOptions(source: Source.cache),
    );
    final medicine = medicineSnapshot.data();
    if (!medicineSnapshot.exists || medicine == null) {
      throw StateError('Medicine must be available offline to undo this dose.');
    }
    final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
    final int restoredAmount =
        (logSnapshot.data()?['doseAmount'] as num?)?.toInt() ??
            request.doseAmount;
    final updatedQuantity = quantity + restoredAmount;
    final batch = firestore.batch();
    batch.update(medicineRef, <String, Object?>{
      'quantity': FieldValue.increment(restoredAmount),
      'status': _statusFor(updatedQuantity, medicine).name,
    });
    final auditRef = medicineRef.collection('inventoryEvents').doc();
    batch.set(auditRef, <String, Object?>{
      'loggedBy': auth.currentUser?.uid,
      'action': 'dose_undo',
      'delta': restoredAmount,
      'before': quantity,
      'after': updatedQuantity,
      'recordedAt': FieldValue.serverTimestamp(),
    });
    batch.delete(logRef);
    await batch.commit();
    return true;
  }

  Future<bool> _record(
    DoseLogRequest request, {
    required String status,
    required bool decrementStock,
    DateTime? snoozedUntil,
  }) async {
    if (request.doseAmount <= 0) {
      throw ArgumentError.value(
        request.doseAmount,
        'doseAmount',
        'Must be positive.',
      );
    }
    if (status == 'snoozed' &&
        (snoozedUntil == null || !snoozedUntil.isAfter(clock.now()))) {
      return false;
    }

    final uid = await _resolveUserId();
    if (uid == null || (profile?.id ?? uid) != request.profileId) {
      throw StateError('Sign in to record a dose action.');
    }

    final user = RoutinePaths(firestore, profile).root(uid);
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

        if (status == 'snoozed' && _isPausedOrDisabled(medicine)) {
          return false;
        }

        final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
        if (decrementStock && quantity < request.doseAmount) {
          throw StateError('Not enough stock to record this dose.');
        }
        if (decrementStock) {
          final int updatedQuantity = quantity - request.doseAmount;
          transaction.update(medicineRef, <String, Object?>{
            'quantity': updatedQuantity,
            'status': _statusFor(updatedQuantity, medicine).name,
          });
          await _appendInventoryEvent(
            transaction: transaction,
            medicineRef: medicineRef,
            action: 'dose_taken',
            delta: -request.doseAmount,
            before: quantity,
            after: updatedQuantity,
          );
        }

        final now = FieldValue.serverTimestamp();
        transaction.set(
          logRef,
          _logData(request, status, now, medicine, snoozedUntil, uid),
        );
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
        snoozedUntil: snoozedUntil,
      );
    }
  }

  Future<bool> _queueOffline({
    required DoseLogRequest request,
    required DocumentReference<Map<String, dynamic>> medicineRef,
    required DocumentReference<Map<String, dynamic>> logRef,
    required String status,
    required bool decrementStock,
    DateTime? snoozedUntil,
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
    if (status == 'snoozed' && _isPausedOrDisabled(medicine)) {
      return false;
    }
    final quantity = (medicine['quantity'] as num?)?.toInt() ?? 0;
    if (decrementStock && quantity < request.doseAmount) {
      throw StateError('Not enough cached stock to record this dose.');
    }

    final batch = firestore.batch();
    if (decrementStock) {
      final int updatedQuantity = quantity - request.doseAmount;
      batch.update(medicineRef, <String, Object?>{
        'quantity': FieldValue.increment(-request.doseAmount),
        'status': _statusFor(updatedQuantity, medicine).name,
      });
      final auditRef = medicineRef.collection('inventoryEvents').doc();
      batch.set(auditRef, <String, Object?>{
        'loggedBy': auth.currentUser?.uid,
        'action': 'dose_taken',
        'delta': -request.doseAmount,
        'before': quantity,
        'after': updatedQuantity,
        'recordedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.set(
      logRef,
      _logData(
        request,
        status,
        FieldValue.serverTimestamp(),
        medicine,
        snoozedUntil,
        auth.currentUser!.uid,
      ),
      SetOptions(merge: true),
    );
    await batch.commit();
    return true;
  }

  Map<String, Object?> _logData(
    DoseLogRequest request,
    String status,
    Object loggedAt,
    Map<String, dynamic> medicine,
    DateTime? snoozedUntil,
    String loggedBy,
  ) =>
      <String, Object?>{
        'profileId': request.profileId,
        'medicineId': request.medicineId,
        'medicineName': medicine['name'] as String? ?? 'Unknown Medicine',
        'medicineStrength': medicine['strength'] as String? ?? '',
        'doseId': request.scheduleId,
        'doseAmount': request.doseAmount,
        'scheduledAt': Timestamp.fromDate(request.scheduledAt),
        if (status == 'taken')
          'actualAt': request.takenAt != null
              ? Timestamp.fromDate(request.takenAt!)
              : loggedAt,
        'status': status,
        'loggedAt': loggedAt,
        'loggedBy': loggedBy,
        if (status == 'taken')
          'takenAt': request.takenAt != null
              ? Timestamp.fromDate(request.takenAt!)
              : loggedAt,
        if (status == 'snoozed' && snoozedUntil != null)
          'snoozedUntil': Timestamp.fromDate(snoozedUntil)
        else
          'snoozedUntil': FieldValue.delete(),
      };

  MedicineStatus _statusFor(int quantity, Map<String, dynamic> medicine) {
    final Object? rawExpiry = medicine['expiryDate'];
    final DateTime expiry = rawExpiry is Timestamp
        ? rawExpiry.toDate()
        : rawExpiry is DateTime
            ? rawExpiry
            : DateTime(1970);
    return statusFor(
      quantity: quantity,
      expiryDate: expiry,
      now: clock.now(),
      alertAt: (medicine['alertAt'] as num?)?.toInt() ?? 10,
    );
  }

  bool _isFinalStatus(Object? status) =>
      status == 'taken' || status == 'skipped';

  bool _isPausedOrDisabled(Map<String, dynamic> medicine) =>
      medicine['remindersPaused'] == true || medicine['alarmEnabled'] == false;

  bool _isNetworkFailure(String code) =>
      code == 'unavailable' ||
      code == 'deadline-exceeded' ||
      code == 'network-request-failed';
}
