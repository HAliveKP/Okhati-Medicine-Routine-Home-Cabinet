import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:okhati/features/dashboard/domain/today_dose.dart';

final todayDoseRepositoryProvider = Provider<TodayDoseRepository>(
  (ref) => TodayDoseRepository(FirebaseFirestore.instance),
);

class TodayDoseRepository {
  TodayDoseRepository(this.firestore);

  final FirebaseFirestore firestore;

  Future<List<TodayDose>> fetchToday({DateTime? now}) async {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));
    final snapshot = await firestore
        .collection('users')
        .doc('current')
        .collection('doseLogs')
        .where('scheduledAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('scheduledAt', isLessThan: Timestamp.fromDate(end))
        .get();

    if (snapshot.docs.isEmpty) return const <TodayDose>[];
    return snapshot.docs
        .map((doc) => TodayDose.fromMap(doc.data()))
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

}
