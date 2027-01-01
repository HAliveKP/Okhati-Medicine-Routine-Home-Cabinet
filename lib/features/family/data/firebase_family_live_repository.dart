import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/models/family_live_models.dart';
import '../domain/models/family_member.dart';
import '../domain/repositories/family_live_repository.dart';

class FirebaseFamilyLiveRepository implements FamilyLiveRepository {
  FirebaseFamilyLiveRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    DateTime Function()? now,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _now = now ?? DateTime.now;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final DateTime Function() _now;

  @override
  Stream<List<FamilyProfile>> watchMembers() {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) return Stream<List<FamilyProfile>>.value(const []);
    return _firestore.collection('users').doc(uid).snapshots().asyncExpand(
      (DocumentSnapshot<Map<String, dynamic>> user) {
        final Object? rawFamilyId = user.data()?['familyId'];
        if (!user.exists || rawFamilyId is! String || rawFamilyId.isEmpty) {
          return Stream<List<FamilyProfile>>.value(const []);
        }
        return _firestore
            .collection('families')
            .doc(rawFamilyId)
            .collection('members')
            .snapshots()
            .map(
              (QuerySnapshot<Map<String, dynamic>> snapshot) =>
                  snapshot.docs.map((doc) {
                final Map<String, dynamic> data = doc.data();
                final String roleName = data['role'] as String? ?? 'viewer';
                final FamilyRole role = FamilyRole.values.firstWhere(
                  (FamilyRole value) => value.name == roleName,
                  orElse: () => FamilyRole.viewer,
                );
                return FamilyProfile(
                  id: doc.id,
                  name: (data['displayName'] as String?)?.trim().isNotEmpty ==
                          true
                      ? (data['displayName'] as String).trim()
                      : 'Okhati member',
                  role: role,
                );
              }).toList(growable: false),
            );
      },
    );
  }

  @override
  Stream<MemberTodaySnapshot> watchMemberToday(String profileId) {
    final DateTime now = _now();
    final DateTime start = DateTime(now.year, now.month, now.day);
    final DateTime end = start.add(const Duration(days: 1));
    final CollectionReference<Map<String, dynamic>> user =
        _firestore.collection('users').doc(profileId).collection('medicines');
    final Query<Map<String, dynamic>> doseLogs = _firestore
        .collection('users')
        .doc(profileId)
        .collection('doseLogs')
        .where('scheduledAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('scheduledAt', isLessThan: Timestamp.fromDate(end));

    late StreamSubscription<QuerySnapshot<Map<String, dynamic>>> medicinesSub;
    late StreamSubscription<QuerySnapshot<Map<String, dynamic>>> logsSub;
    QuerySnapshot<Map<String, dynamic>>? medicinesSnapshot;
    QuerySnapshot<Map<String, dynamic>>? logsSnapshot;
    Timer? statusRefresh;
    late final StreamController<MemberTodaySnapshot> controller;
    controller = StreamController<MemberTodaySnapshot>(
      onListen: () {
        medicinesSub = user.snapshots(includeMetadataChanges: true).listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            medicinesSnapshot = snapshot;
            _emitToday(
              controller,
              medicinesSnapshot,
              logsSnapshot,
              start,
              _now(),
            );
          },
          onError: controller.addError,
        );
        logsSub = doseLogs.snapshots(includeMetadataChanges: true).listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            logsSnapshot = snapshot;
            _emitToday(
              controller,
              medicinesSnapshot,
              logsSnapshot,
              start,
              _now(),
            );
          },
          onError: controller.addError,
        );
        statusRefresh = Timer.periodic(
          const Duration(minutes: 1),
          (_) => _emitToday(
            controller,
            medicinesSnapshot,
            logsSnapshot,
            start,
            _now(),
          ),
        );
      },
      onCancel: () async {
        statusRefresh?.cancel();
        await medicinesSub.cancel();
        await logsSub.cancel();
      },
    );
    return controller.stream;
  }

  void _emitToday(
    StreamController<MemberTodaySnapshot> controller,
    QuerySnapshot<Map<String, dynamic>>? medicinesSnapshot,
    QuerySnapshot<Map<String, dynamic>>? logsSnapshot,
    DateTime day,
    DateTime now,
  ) {
    if (!controller.hasListener ||
        medicinesSnapshot == null ||
        logsSnapshot == null) {
      return;
    }
    final Map<String, Map<String, dynamic>> logsByDoseId =
        <String, Map<String, dynamic>>{
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in logsSnapshot.docs)
        if (doc.data()['doseId'] is String)
          doc.data()['doseId'] as String: doc.data(),
    };
    final List<MemberDose> doses = <MemberDose>[];
    for (final QueryDocumentSnapshot<Map<String, dynamic>> medicineDoc
        in medicinesSnapshot.docs) {
      final Map<String, dynamic> medicine = medicineDoc.data();
      if (medicine['remindersPaused'] == true ||
          medicine['alarmEnabled'] == false) {
        continue;
      }
      final List<int> weekdays =
          (medicine['reminderDays'] as List<dynamic>? ?? const [])
              .whereType<num>()
              .map((num value) => value.toInt())
              .toList(growable: false);
      final DateTime? courseStart = _readDate(medicine['courseStartDate']);
      final DateTime? courseEnd = _readDate(medicine['courseEndDate']);
      if (courseStart != null &&
          _dayOnly(day).isBefore(_dayOnly(courseStart))) {
        continue;
      }
      if (courseEnd != null && _dayOnly(day).isAfter(_dayOnly(courseEnd))) {
        continue;
      }
      if (weekdays.isNotEmpty && !weekdays.contains(day.weekday - 1)) continue;
      final List<String> times =
          (medicine['reminderTimes'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toSet()
              .toList(growable: false);
      for (final String time in times) {
        final List<String> pieces = time.split(':');
        if (pieces.length != 2) continue;
        final int? hour = int.tryParse(pieces[0]);
        final int? minute = int.tryParse(pieces[1]);
        if (hour == null || minute == null || hour > 23 || minute > 59) {
          continue;
        }
        final DateTime scheduledAt =
            DateTime(day.year, day.month, day.day, hour, minute);
        final String doseId = _doseId(medicineDoc.id, scheduledAt);
        final Map<String, dynamic>? log = logsByDoseId[doseId];
        final String? status = log?['status'] as String?;
        final DateTime? snoozedUntil = _readDate(log?['snoozedUntil']);
        final MemberDoseStatus doseStatus = switch (status) {
          'taken' => MemberDoseStatus.taken,
          'skipped' => MemberDoseStatus.skipped,
          'missed' => MemberDoseStatus.missed,
          _ => snoozedUntil != null && snoozedUntil.isAfter(now)
              ? MemberDoseStatus.pending
              : now.isAfter(scheduledAt.add(const Duration(minutes: 60)))
                  ? MemberDoseStatus.missed
                  : MemberDoseStatus.pending,
        };
        doses.add(
          MemberDose(
            id: doseId,
            medicineId: medicineDoc.id,
            medicineName: medicine['name'] as String? ?? '',
            strength: medicine['strength'] as String? ?? '',
            scheduledAt: scheduledAt,
            status: doseStatus,
          ),
        );
      }
    }
    doses.sort(
      (MemberDose a, MemberDose b) => a.scheduledAt.compareTo(b.scheduledAt),
    );
    controller.add(
      MemberTodaySnapshot(
        doses: List<MemberDose>.unmodifiable(doses),
        isFromCache: medicinesSnapshot.metadata.isFromCache ||
            logsSnapshot.metadata.isFromCache,
      ),
    );
  }

  String _doseId(String medicineId, DateTime at) =>
      '${at.year.toString().padLeft(4, '0')}'
      '${at.month.toString().padLeft(2, '0')}'
      '${at.day.toString().padLeft(2, '0')}_$medicineId'
      '_${at.hour.toString().padLeft(2, '0')}'
      '${at.minute.toString().padLeft(2, '0')}';

  DateTime? _readDate(Object? value) => value is Timestamp
      ? value.toDate()
      : value is DateTime
          ? value
          : null;

  DateTime _dayOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
