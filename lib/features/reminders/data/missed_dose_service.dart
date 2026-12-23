import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../history/domain/models/dose_log.dart' as history;
import '../../history/domain/repositories/dose_history_repository.dart';
import '../../medicine/domain/repositories/medicine_repository.dart';
import '../domain/missed_dose_checker.dart';
import '../domain/models/dose_log_request.dart';

/// Orchestration service for US16: auto-marking missed doses.
///
/// Fetches medicines and logs, calls [MissedDoseChecker], then writes
/// any eligible missed slots to Firestore using a safe set-with-check
/// pattern so that a later "taken" action can still overwrite the missed log.
class MissedDoseService {
  MissedDoseService({
    required this.medicineRepository,
    required this.doseHistoryRepository,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    MissedDoseChecker? checker,
  })  : _firestoreOverride = firestore,
        _authOverride = auth,
        _checker = checker ?? const MissedDoseChecker();

  final MedicineRepository medicineRepository;
  final DoseHistoryRepository doseHistoryRepository;
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseAuth? _authOverride;
  final MissedDoseChecker _checker;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  /// Checks all medicines for missed doses and writes Firestore records.
  ///
  /// Returns the number of new missed-dose records written.
  Future<int> checkAndMarkMissedDoses({required String profileId}) async {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null || uid != profileId) return 0;

    final DateTime now = DateTime.now();
    final DateTime windowStart =
        DateTime(now.year, now.month, now.day).subtract(const Duration(days: 90));

    final List<dynamic> results = await Future.wait([
      medicineRepository.listMedicines(),
      doseHistoryRepository.getDoseLogs(profileId, windowStart, now),
    ]);

    final medicines = results[0] as List;
    final logs = results[1] as List<history.DoseLog>;

    final List<MissableDose> toMark = _checker.findMissableDoses(
      medicines.cast(),
      logs,
      now,
    );

    if (toMark.isEmpty) return 0;

    final CollectionReference<Map<String, dynamic>> logsRef =
        _firestore.collection('users').doc(uid).collection('doseLogs');

    int written = 0;
    for (final MissableDose dose in toMark) {
      final String docId = Uri.encodeComponent(dose.doseId);
      final DocumentReference<Map<String, dynamic>> ref =
          logsRef.doc(docId);
      try {
        await _firestore.runTransaction<void>((transaction) async {
          final DocumentSnapshot<Map<String, dynamic>> snap =
              await transaction.get(ref);
          if (snap.exists) {
            final String? status =
                snap.data()?['status'] as String?;
            // Don't overwrite a terminal or same-status record.
            if (status == 'taken' ||
                status == 'skipped' ||
                status == 'missed') {
              return;
            }
          }
          transaction.set(ref, <String, Object?>{
            'profileId': profileId,
            'medicineId': dose.medicineId,
            'medicineName': dose.medicineName,
            'medicineStrength': dose.medicineStrength,
            'doseId': dose.doseId,
            'doseAmount': dose.doseAmount,
            'scheduledAt': Timestamp.fromDate(dose.scheduledAt),
            'status': 'missed',
            'loggedAt': FieldValue.serverTimestamp(),
          });
        });
        written++;
      } catch (_) {
        // Network or concurrency errors — continue to next dose.
      }
    }
    return written;
  }
}
