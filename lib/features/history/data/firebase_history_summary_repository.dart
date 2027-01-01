import 'package:firebase_auth/firebase_auth.dart';
import '../../family/domain/models/managed_profile.dart';

import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../medicine/domain/models/medicine.dart';
import '../../medicine/domain/models/medicine_stats.dart';
import '../../medicine/domain/repositories/medicine_repository.dart';
import '../domain/models/dose_log.dart';
import '../domain/models/history_entry.dart';
import '../domain/repositories/dose_history_repository.dart';
import '../domain/repositories/history_repository.dart';

/// Adapts persisted dose logs to the existing History and Weekly Insight UI.
class FirebaseHistorySummaryRepository implements HistoryRepository {
  FirebaseHistorySummaryRepository({
    required this.doseHistoryRepository,
    required this.medicineRepository,
    Clock? clock,
    FirebaseAuth? auth,
    this.profile,
  })  : clock = clock ?? const RealClock(),
        auth = auth ?? FirebaseAuth.instance;

  final DoseHistoryRepository doseHistoryRepository;
  final MedicineRepository medicineRepository;
  final ManagedProfile? profile;
  final Clock clock;
  final FirebaseAuth auth;

  @override
  Future<List<HistoryEntry>> listEntries({int pageCount = 1}) async {
    final String? profileId =
        auth.currentUser == null ? null : profile?.id ?? auth.currentUser!.uid;
    if (profileId == null) return const <HistoryEntry>[];
    final DateTime now = clock.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    // Each page covers 30 days; pageCount=1 gives 30 days, pageCount=2 gives 60…
    final DateTime startDate = today.subtract(Duration(days: 30 * pageCount));
    final List<DoseLog> logs = await doseHistoryRepository.getDoseLogs(
      profileId,
      startDate,
      now,
    );
    return logs.where((log) => log.status != DoseStatus.snoozed).map((log) {
      final DateTime logDay = DateTime(
        log.scheduledAt.year,
        log.scheduledAt.month,
        log.scheduledAt.day,
      );
      return HistoryEntry(
        time: hhmm(log.scheduledAt),
        medicine: log.medicineName,
        strength: log.medicineStrength,
        status: _historyStatus(log.status),
        isYesterday: logDay == today.subtract(const Duration(days: 1)),
        scheduledAt: log.scheduledAt,
      );
    }).toList(growable: false)
      ..sort((a, b) => b.scheduledAt!.compareTo(a.scheduledAt!));
  }

  @override
  Future<WeeklyStats> loadWeeklyStats() async {
    final String? profileId =
        auth.currentUser == null ? null : profile?.id ?? auth.currentUser!.uid;
    if (profileId == null) {
      return const WeeklyStats(
        takenPercent: 0,
        missedCount: 0,
        lowStockCount: 0,
        dailyTaken: <int>[0, 0, 0, 0, 0, 0, 0],
      );
    }

    final DateTime now = clock.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime weekStart = today.subtract(Duration(days: now.weekday - 1));
    final DateTime weekEnd = weekStart.add(const Duration(days: 7));
    final List<DoseLog> logs = await doseHistoryRepository.getDoseLogs(
      profileId,
      weekStart,
      weekEnd.subtract(const Duration(microseconds: 1)),
    );
    final List<DoseLog> countedLogs = logs
        .where((log) => log.status != DoseStatus.snoozed)
        .toList(growable: false);
    final int takenCount =
        countedLogs.where((log) => log.status == DoseStatus.taken).length;
    final List<Medicine> medicines = await medicineRepository.listMedicines();
    final MedicineStats medicineStats = MedicineStats.fromMedicines(medicines);
    final List<int> dailyTaken = List<int>.generate(
      7,
      (index) {
        final DateTime day = weekStart.add(Duration(days: index));
        return countedLogs.where((log) {
          return log.status == DoseStatus.taken &&
              log.scheduledAt.year == day.year &&
              log.scheduledAt.month == day.month &&
              log.scheduledAt.day == day.day;
        }).length;
      },
      growable: false,
    );

    return WeeklyStats(
      takenPercent: countedLogs.isEmpty
          ? 0
          : (takenCount * 100 / countedLogs.length).round(),
      missedCount:
          countedLogs.where((log) => log.status == DoseStatus.missed).length,
      lowStockCount: medicineStats.lowStock,
      dailyTaken: dailyTaken,
    );
  }

  HistoryStatus _historyStatus(DoseStatus status) => switch (status) {
        DoseStatus.taken => HistoryStatus.taken,
        DoseStatus.missed => HistoryStatus.missed,
        DoseStatus.skipped => HistoryStatus.skipped,
        DoseStatus.snoozed => HistoryStatus.due,
      };
}
