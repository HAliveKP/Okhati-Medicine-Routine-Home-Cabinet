import 'dart:convert';

import '../../medicine/domain/models/medicine.dart';

/// A single OS notification request for one medicine schedule.
class MedicineReminderPlan {
  const MedicineReminderPlan({
    required this.id,
    required this.payload,
    required this.scheduledAt,
    required this.repeatsWeekly,
    required this.medicine,
  });

  final int id;
  final String payload;
  final DateTime scheduledAt;
  final bool repeatsWeekly;
  final Medicine medicine;
}

/// Converts each saved medicine schedule into independent notification IDs.
///
/// Schedules without an end date use one weekly OS alarm per weekday/time.
/// Schedules with an end date use one alarm per remaining occurrence, so the
/// OS cannot restore a repeating reminder beyond the course end date.
class MedicineReminderPlanner {
  const MedicineReminderPlanner();

  List<MedicineReminderPlan> plan({
    required String userId,
    required Iterable<Medicine> medicines,
    required DateTime now,
  }) {
    final Map<int, MedicineReminderPlan> byId = <int, MedicineReminderPlan>{};

    for (final Medicine medicine in medicines) {
      if (!medicine.alarmEnabled ||
          medicine.remindersPaused ||
          medicine.reminderDays.isEmpty ||
          medicine.reminderTimes.isEmpty) {
        continue;
      }

      final Set<int> days = medicine.reminderDays
          .where((int day) => day >= 0 && day <= 6)
          .toSet();
      if (days.isEmpty) continue;

      final List<String> times = medicine.reminderTimes
          .map(_parseTime)
          .whereType<String>()
          .toSet()
          .toList()
        ..sort();
      if (times.isEmpty) continue;

      final DateTime today = _dayOnly(now);
      final DateTime start = _maxDay(
        today,
        medicine.courseStartDate == null
            ? today
            : _dayOnly(medicine.courseStartDate!),
      );
      final DateTime? end = medicine.courseEndDate == null
          ? null
          : _dayOnly(medicine.courseEndDate!);
      if (end != null && (end.isBefore(today) || end.isBefore(start))) continue;

      if (end == null && !start.isAfter(today)) {
        for (final int day in days) {
          for (final String time in times) {
            final DateTime next = _nextWeeklyOccurrence(
              now: now,
              notBefore: start,
              weekday: day + 1,
              time: time,
            );
            _add(
              byId,
              userId: userId,
              medicine: medicine,
              scheduleKey: 'weekly:$day:${time.replaceAll(':', '')}',
              scheduledAt: next,
              repeatsWeekly: true,
              courseEndDate: end,
            );
          }
        }
      } else {
        // Weekly matching alarms cannot encode a future start date. Keep a
        // year of one-shot occurrences for a future-start, open-ended course;
        // the app refreshes this window whenever it returns to the foreground.
        final DateTime lastDay = end ?? start.add(const Duration(days: 366));
        for (DateTime day = start;
            !day.isAfter(lastDay);
            day = day.add(const Duration(days: 1))) {
          final int weekday = day.weekday - 1;
          if (!days.contains(weekday)) continue;
          for (final String time in times) {
            final DateTime occurrence = _atTime(day, time);
            if (!occurrence.isAfter(now)) continue;
            _add(
              byId,
              userId: userId,
              medicine: medicine,
              scheduleKey: 'once:${_dateKey(day)}:${time.replaceAll(':', '')}',
              scheduledAt: occurrence,
              repeatsWeekly: false,
              courseEndDate: end,
            );
          }
        }
      }
    }

    final List<MedicineReminderPlan> result = byId.values.toList()
      ..sort((a, b) => a.payload.compareTo(b.payload));
    return result;
  }

  void _add(
    Map<int, MedicineReminderPlan> byId, {
    required String userId,
    required Medicine medicine,
    required String scheduleKey,
    required DateTime scheduledAt,
    required bool repeatsWeekly,
    required DateTime? courseEndDate,
  }) {
    final String endDate =
        courseEndDate == null ? '-' : _dateKey(courseEndDate);
    final String key = '$userId|${medicine.id}|$scheduleKey|$endDate';
    final String payload = 'okhati-reminder-v1|$key';
    final int id = notificationIdFor(key);
    final MedicineReminderPlan plan = MedicineReminderPlan(
      id: id,
      payload: payload,
      scheduledAt: scheduledAt,
      repeatsWeekly: repeatsWeekly,
      medicine: medicine,
    );
    final MedicineReminderPlan? previous = byId[id];
    if (previous != null && previous.payload != payload) {
      throw StateError('Medicine reminder notification ID collision: $id');
    }
    byId[id] = plan;
  }

  /// Stable FNV-1a ID derived from the user, medicine and schedule slot.
  ///
  /// The collision check in [plan] prevents two active requests from silently
  /// replacing one another if a hash collision is ever encountered.
  static int notificationIdFor(String key) {
    var hash = 0x811c9dc5;
    for (final int byte in utf8.encode(key)) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
    final int id = hash & 0x7fffffff;
    return id == 0 ? 1 : id;
  }
}

DateTime _nextWeeklyOccurrence({
  required DateTime now,
  required DateTime notBefore,
  required int weekday,
  required String time,
}) {
  final int daysAhead = (weekday - now.weekday + 7) % 7;
  DateTime candidate = _atTime(
    DateTime(now.year, now.month, now.day).add(Duration(days: daysAhead)),
    time,
  );
  while (!candidate.isAfter(now) || candidate.isBefore(notBefore)) {
    candidate = candidate.add(const Duration(days: 7));
  }
  return candidate;
}

String? _parseTime(String value) {
  final List<String> parts = value.split(':');
  if (parts.length != 2) return null;
  final int? hour = int.tryParse(parts[0]);
  final int? minute = int.tryParse(parts[1]);
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

DateTime _atTime(DateTime day, String time) {
  final List<String> parts = time.split(':');
  return DateTime(
    day.year,
    day.month,
    day.day,
    int.parse(parts[0]),
    int.parse(parts[1]),
  );
}

DateTime _dayOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime _maxDay(DateTime first, DateTime second) =>
    first.isAfter(second) ? first : second;

String _dateKey(DateTime value) => '${value.year.toString().padLeft(4, '0')}'
    '${value.month.toString().padLeft(2, '0')}'
    '${value.day.toString().padLeft(2, '0')}';
