import '../../../history/domain/models/dose_log.dart';

class MedicineHistory {
  MedicineHistory(Iterable<DoseLog> source, String medicineId)
      : logs = (source
            .where(
              (log) =>
                  log.medicineId == medicineId &&
                  (log.status == DoseStatus.taken ||
                      log.status == DoseStatus.missed ||
                      log.status == DoseStatus.skipped),
            )
            .toList()
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt)));

  final List<DoseLog> logs;

  double get adherence => logs.isEmpty
      ? 0
      : 100 *
          logs.where((log) => log.status == DoseStatus.taken).length /
          logs.length;

  List<DoseLog> onDay(DateTime day) => logs.where((log) {
        final date = log.scheduledAt.toLocal();
        return date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).toList(growable: false);
}
