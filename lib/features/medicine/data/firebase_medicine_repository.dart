import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:timezone/timezone.dart' as tz;

import 'medicine_photo_service.dart';
import '../../family/data/routine_paths.dart';
import '../../family/domain/models/managed_profile.dart';
import '../../../core/utils/clock.dart';
import '../domain/models/medicine.dart';
import '../domain/models/medicine_status.dart';
import '../domain/repositories/medicine_repository.dart';
import '../domain/repositories/inventory_repository.dart';

/// Stores each person's cabinet beneath their private Firestore user document.
class FirebaseMedicineRepository
    implements
        MedicineRepository,
        SimilarMedicineSearchRepository,
        InventoryRepository,
        MedicineInventoryAuditRepository {
  FirebaseMedicineRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.clock = const RealClock(),
    this.warningDays = 30,
    this.profile,
  })  : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final Clock clock;
  final int warningDays;
  final ManagedProfile? profile;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      RoutinePaths(firestore, profile).root(uid).collection('medicines');

  String? get _uid => auth.currentUser?.uid;

  String _requireUid() =>
      _uid ?? (throw StateError('Sign in to manage your medicine cabinet.'));

  @override
  Future<List<Medicine>> listMedicines({String? filter}) async {
    final uid = _uid;
    if (uid == null) return const <Medicine>[];
    final snapshot = await _collection(uid).get();
    final query = filter?.trim().toLowerCase() ?? '';
    final medicines = snapshot.docs
        .map(_fromDocument)
        .where(
          (medicine) =>
              query.isEmpty || medicine.name.toLowerCase().contains(query),
        )
        .toList(growable: true);
    medicines
        .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return medicines;
  }

  @override
  Future<Medicine?> getMedicine(String id) async {
    final uid = _uid;
    if (uid == null) return null;
    final document = await _collection(uid).doc(id).get();
    return document.exists ? _fromDocument(document) : null;
  }

  @override
  Future<void> addMedicine(Medicine medicine) async {
    await _collection(_requireUid()).doc(medicine.id).set(_toMap(medicine));
  }

  @override
  Future<void> updateMedicine(Medicine medicine) async {
    await _collection(_requireUid())
        .doc(medicine.id)
        .set(_toMap(medicine), SetOptions(merge: true));
  }

  @override
  Future<void> deleteMedicine(String id) async {
    // Dose logs live in a separate collection and are deliberately preserved.
    final String uid = _requireUid();
    final medicine = _collection(uid).doc(id);
    final snapshot = await medicine.get();
    if (!snapshot.exists) return;
    if (profile == null) {
      await MedicinePhotoService(
        firestore: firestore,
        storage: FirebaseStorage.instance,
        auth: auth,
      ).removeMedicinePhoto(medicineId: id);
    }
    await medicine.delete();
  }

  @override
  Future<void> markTaken(String id) async {
    final reference = _collection(_requireUid()).doc(id);
    await firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('Medicine not found: $id');
      final medicine = _fromDocument(snapshot);
      if (medicine.quantity <= 0) return;
      final quantity = medicine.quantity - 1;
      transaction.update(reference, {
        'quantity': quantity,
        'status': statusFor(
          quantity: quantity,
          expiryDate: medicine.expiryDate,
          now: clock.now(),
          alertAt: medicine.alertAt,
        ).name,
      });
      final audit = reference.collection('inventoryEvents').doc();
      transaction.set(audit, {
        'action': 'dose_taken',
        'delta': -1,
        'before': medicine.quantity,
        'after': quantity,
        'loggedBy': _requireUid(),
        'recordedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<Medicine> restock(
    String medicineId,
    int amount, {
    String? note,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive');
    }
    final reference = _collection(_requireUid()).doc(medicineId);
    return firestore.runTransaction<Medicine>((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('Medicine not found: $medicineId');
      final medicine = _fromDocument(snapshot);
      final quantity = medicine.quantity + amount;
      final updated = medicine.copyWith(
        quantity: quantity,
        status: statusFor(
          quantity: quantity,
          expiryDate: medicine.expiryDate,
          now: clock.now(),
          alertAt: medicine.alertAt,
        ),
      );
      transaction.update(
        reference,
        {'quantity': quantity, 'status': updated.status.name},
      );
      final audit = reference.collection('inventoryEvents').doc();
      transaction.set(audit, {
        'action': 'restock',
        'delta': amount,
        'before': medicine.quantity,
        'after': quantity,
        'note': note?.trim(),
        'loggedBy': _requireUid(),
        'recordedAt': FieldValue.serverTimestamp(),
      });
      return updated;
    });
  }

  @override
  Future<List<InventoryEvent>> inventoryEvents(String medicineId) async {
    final uid = _uid;
    if (uid == null) return const [];
    final snapshot = await _collection(uid)
        .doc(medicineId)
        .collection('inventoryEvents')
        .orderBy('recordedAt', descending: true)
        .limit(50)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final timestamp = data['recordedAt'];
      return InventoryEvent(
        action: data['action'] as String? ?? 'stock_change',
        delta: (data['delta'] as num?)?.toInt() ?? 0,
        before: (data['before'] as num?)?.toInt() ?? 0,
        after: (data['after'] as num?)?.toInt() ?? 0,
        at: timestamp is Timestamp ? timestamp.toDate() : null,
      );
    }).toList(growable: false);
  }

  @override
  Future<void> recordInventoryEvent({
    required String medicineId,
    required String action,
    required int delta,
    required int before,
    required int after,
  }) async {
    final audit = _collection(_requireUid())
        .doc(medicineId)
        .collection('inventoryEvents')
        .doc();
    await audit.set({
      'action': action,
      'delta': delta,
      'before': before,
      'after': after,
      'loggedBy': _requireUid(),
      'recordedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<List<Medicine>> watchMedicines() {
    return auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value(const <Medicine>[]);
      return _collection(user.uid).snapshots().map((snapshot) {
        final medicines = snapshot.docs.map(_fromDocument).toList();
        medicines.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        return medicines;
      });
    });
  }

  @override
  Future<List<Medicine>> findSimilarMedicines({
    required String name,
    required String strength,
  }) async {
    final normalizedName = _normalize(name);
    final normalizedStrength = _normalize(strength);
    final medicines = await listMedicines();
    return medicines.where((medicine) {
      final existingName = _normalize(medicine.name);
      final existingStrength = _normalize(medicine.strength);
      final strengthMatches =
          normalizedStrength.isEmpty || existingStrength == normalizedStrength;
      return strengthMatches && _isSimilarName(normalizedName, existingName);
    }).toList(growable: false);
  }

  Medicine _fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) =>
      _fromData(doc.id, doc.data() ?? const <String, dynamic>{});

  Medicine _fromData(String id, Map<String, dynamic> data) {
    final quantity = (data['quantity'] as num?)?.toInt() ?? 0;
    final expiryDate = _readDate(data['expiryDate']) ?? DateTime(1970);
    final now = clock.now();
    final alertAt = (data['alertAt'] as num?)?.toInt() ?? 10;
    return Medicine(
      id: id,
      name: data['name'] as String? ?? '',
      strength: data['strength'] as String? ?? '',
      quantity: quantity,
      expiryDate: expiryDate,
      status: statusFor(
        quantity: quantity,
        expiryDate: expiryDate,
        now: now,
        alertAt: alertAt,
        warningDays: warningDays,
      ),
      conditionTag: data['conditionTag'] as String?,
      conditionTags: (data['conditionTags'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      imageAsset: profile == null ? data['imageAsset'] as String? : null,
      imageUrl: profile == null ? data['imageUrl'] as String? : null,
      notes: data['notes'] as String?,
      form: data['form'] as String?,
      doseInstruction: data['doseInstruction'] as String?,
      alertAt: alertAt,
      reminderTimes: (data['reminderTimes'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      reminderDays: (data['reminderDays'] as List<dynamic>? ?? const [])
          .whereType<num>()
          .map((day) => day.toInt())
          .toSet(),
      doseAmount: (data['doseAmount'] as num?)?.toInt() ?? 1,
      alarmEnabled: data['alarmEnabled'] as bool? ?? true,
      courseStartDate: _readDate(data['courseStartDate']),
      courseEndDate: _readDate(data['courseEndDate']),
      remindersPaused: data['remindersPaused'] as bool? ?? false,
      pausedAt: _readDate(data['pausedAt']),
      remindersResumeAt:
          _readDate(data['remindersResumeAt'] ?? data['resumeAt']),
      takenLast7Days: (data['takenLast7Days'] as num?)?.toInt() ?? 0,
      missedLast7Days: (data['missedLast7Days'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> _toMap(Medicine medicine) => {
        'name': medicine.name,
        'strength': medicine.strength,
        'quantity': medicine.quantity,
        'expiryDate': Timestamp.fromDate(medicine.expiryDate),
        'status': medicine.status.name,
        'conditionTag': medicine.conditionTag,
        'conditionTags': medicine.conditionTags,
        'imageAsset': medicine.imageAsset,
        'imageUrl': medicine.imageUrl,
        'notes': medicine.notes,
        'form': medicine.form,
        'doseInstruction': medicine.doseInstruction,
        'alertAt': medicine.alertAt,
        'reminderTimes': medicine.reminderTimes,
        'timeZone': tz.local.name,
        'scheduleUpdatedAt': FieldValue.serverTimestamp(),
        'reminderDays': medicine.reminderDays.toList()..sort(),
        'doseAmount': medicine.doseAmount,
        'alarmEnabled': medicine.alarmEnabled,
        'courseStartDate': medicine.courseStartDate == null
            ? null
            : Timestamp.fromDate(medicine.courseStartDate!),
        'courseEndDate': medicine.courseEndDate == null
            ? null
            : Timestamp.fromDate(medicine.courseEndDate!),
        'remindersPaused': medicine.remindersPaused,
        'resumeAt': (medicine.resumeAt ?? medicine.remindersResumeAt) == null
            ? null
            : Timestamp.fromDate(
                (medicine.resumeAt ?? medicine.remindersResumeAt)!,
              ),
        'pausedAt': medicine.pausedAt == null
            ? null
            : Timestamp.fromDate(medicine.pausedAt!),
        'remindersResumeAt': medicine.remindersResumeAt == null
            ? (medicine.resumeAt == null
                ? null
                : Timestamp.fromDate(medicine.resumeAt!))
            : Timestamp.fromDate(medicine.remindersResumeAt!),
        'takenLast7Days': medicine.takenLast7Days,
        'missedLast7Days': medicine.missedLast7Days,
      };

  DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

String _normalize(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

bool _isSimilarName(String first, String second) {
  if (first.isEmpty || second.isEmpty) return false;
  if (first == second || first.contains(second) || second.contains(first)) {
    return true;
  }
  return _editDistance(first, second) <= (first.length < 7 ? 1 : 2);
}

int _editDistance(String first, String second) {
  final previous = List<int>.generate(second.length + 1, (index) => index);
  for (final row
      in Iterable<int>.generate(first.length, (index) => index + 1)) {
    final current = List<int>.filled(second.length + 1, row);
    for (var column = 1; column <= second.length; column++) {
      final replacement = previous[column - 1] +
          (first.codeUnitAt(row - 1) == second.codeUnitAt(column - 1) ? 0 : 1);
      current[column] = <int>[
        current[column - 1] + 1,
        previous[column] + 1,
        replacement,
      ].reduce((a, b) => a < b ? a : b);
    }
    previous.setAll(0, current);
  }
  return previous.last;
}
