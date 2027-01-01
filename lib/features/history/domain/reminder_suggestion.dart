import 'models/dose_log.dart';

class ReminderSuggestion {
  const ReminderSuggestion(
    this.medicineId,
    this.medicineName,
    this.minutesLater,
  );
  final String medicineId;
  final String medicineName;
  final int minutesLater;
}

/// Suggests reviewing a reminder after repeated late logs for the same medicine.
/// The user must review and save any schedule changes themselves.
ReminderSuggestion? suggestReminderReview(List<DoseLog> logs) {
  final delays = <String, List<int>>{};
  final names = <String, String>{};
  for (final log in logs) {
    final actual = log.actualAt ?? log.takenAt;
    if (log.status != DoseStatus.taken ||
        actual == null ||
        log.medicineId.isEmpty) {
      continue;
    }
    final delay = actual.difference(log.scheduledAt).inMinutes;
    if (delay < -120 || delay > 120) continue;
    delays.putIfAbsent(log.medicineId, () => []).add(delay);
    names[log.medicineId] = log.medicineName;
  }
  ReminderSuggestion? best;
  for (final entry in delays.entries) {
    if (entry.value.length < 5) continue;
    final sorted = entry.value..sort();
    final median = sorted[sorted.length ~/ 2];
    final consistent =
        sorted.where((delay) => (delay - median).abs() <= 20).length;
    if (consistent >= 5 &&
        median >= 30 &&
        (best == null || median > best.minutesLater)) {
      best = ReminderSuggestion(entry.key, names[entry.key]!, median);
    }
  }
  return best;
}
