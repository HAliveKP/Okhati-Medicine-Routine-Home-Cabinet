import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/utils/clock.dart';
import '../../../core/settings/domain/app_preferences.dart';
import 'notification_appearance.dart';
import '../../medicine/domain/models/medicine.dart';
import '../../medicine/domain/models/expiry_warning.dart';
import '../domain/models/dose_log_request.dart';
import '../domain/reminder_scheduler.dart';
import '../domain/repositories/notification_scheduler.dart';
import '../presentation/reminder_action_handler.dart';

typedef NotificationActionLabels
    = Future<(String taken, String snooze, String skip)> Function();

class LocalNotificationScheduler
    implements NotificationScheduler, ReminderScheduler {
  LocalNotificationScheduler(
    this.plugin,
    this.clock, {
    this.actionLabels,
    this.loadPreferences,
  });

  final FlutterLocalNotificationsPlugin plugin;
  final Clock clock;
  final NotificationActionLabels? actionLabels;
  final Future<AppPreferences> Function()? loadPreferences;
  final Map<String, Set<int>> _ids = {};

  static int _baseHash(String medicine, DateTime at) {
    final value =
        '${medicine}_${at.year}_${at.month}_${at.day}_${at.hour}_${at.minute}';
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  /// Stable ID for a regular scheduled reminder (bit 30 = 0).
  @visibleForTesting
  static int stableRegularId(String medicine, DateTime at) =>
      _baseHash(medicine, at) & 0x3fffffff;

  /// Stable ID for a snoozed reminder (bit 30 = 1), guaranteed not to
  /// collide with [stableRegularId].
  @visibleForTesting
  static int stableSnoozeId(String medicine, DateTime at) =>
      (_baseHash(medicine, at) & 0x3fffffff) | 0x40000000;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> rescheduleAll(List<MedicineSchedule> schedules) async {
    final pending = await plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (!ExpiryWarning.isExpiryPayload(request.payload)) {
        await plugin.cancel(request.id);
      }
    }
    _ids.clear();
    for (final schedule in schedules) {
      await replaceSchedule(
        medicineId: schedule.id,
        title: schedule.title,
        body: schedule.body,
        dates: schedule.dates,
        doseAmount: schedule.doseAmount,
        profileId: schedule.profileId,
      );
    }
  }

  @override
  Future<bool> requestPermissions() async {
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final notifications =
        await android?.requestNotificationsPermission() ?? true;
    final exact = await android?.requestExactAlarmsPermission() ?? true;
    return notifications && exact;
  }

  @override
  Future<void> replaceSchedule({
    required String medicineId,
    required String title,
    required String body,
    required List<DateTime> dates,
    int doseAmount = 1,
    String? profileId,
  }) async {
    await cancelMedicine(medicineId);
    if ((await loadPreferences?.call())
            ?.disabledMedicineIds
            .contains(medicineId) ==
        true) {
      return;
    }
    final ids = <int>{};
    for (final date in dates.where((date) => date.isAfter(clock.now()))) {
      final id = stableRegularId(medicineId, date);
      ids.add(id);
      final String? payload = _actionPayload(
        medicineId,
        date,
        doseAmount: doseAmount,
        title: title,
        body: body,
        profileId: profileId,
      );
      await _scheduleNotification(
        id: id,
        title: title,
        body: body,
        at: date,
        payload: payload,
      );
    }
    _ids[medicineId] = ids;
  }

  @override
  Future<void> scheduleSnooze({
    required DoseLogRequest request,
    required DateTime snoozedUntil,
  }) async {
    if ((await loadPreferences?.call())
            ?.disabledMedicineIds
            .contains(request.medicineId) ==
        true) {
      return;
    }
    if (!snoozedUntil.isAfter(clock.now())) {
      throw ArgumentError.value(snoozedUntil, 'snoozedUntil', 'Must be future');
    }
    final String title = request.notificationTitle?.trim().isNotEmpty == true
        ? request.notificationTitle!.trim()
        : 'Medicine reminder';
    final String body = request.notificationBody ?? '';
    final int regularId =
        stableRegularId(request.medicineId, request.scheduledAt);
    final int snoozeId =
        stableSnoozeId(request.medicineId, request.scheduledAt);
    await plugin.cancel(regularId);
    await plugin.cancel(snoozeId);
    await _scheduleNotification(
      id: snoozeId,
      title: title,
      body: body,
      at: snoozedUntil,
      payload: encodeDoseRequest(request),
    );
    final tracked = _ids.putIfAbsent(request.medicineId, () => <int>{});
    tracked.remove(regularId);
    tracked.add(snoozeId);
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    required String? payload,
  }) async {
    final labels = await actionLabels?.call() ?? ('Taken', 'Snooze', 'Skip');
    final preferences = await loadPreferences?.call() ?? const AppPreferences();
    if (payload != null &&
        preferences.disabledMedicineIds.contains(
          Uri.decodeComponent(payload.split('|').first),
        )) {
      return;
    }
    await plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(at, tz.local),
      NotificationDetails(
        android: NotificationAppearance.forTime(
          at,
          preferences,
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction(
              'taken',
              labels.$1,
              showsUserInterface: false,
              cancelNotification: false,
            ),
            AndroidNotificationAction(
              'snooze',
              labels.$2,
              showsUserInterface: true,
              cancelNotification: false,
            ),
            AndroidNotificationAction(
              'skip',
              labels.$3,
              showsUserInterface: false,
              cancelNotification: false,
            ),
          ],
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  String? _actionPayload(
    String medicineId,
    DateTime at, {
    required int doseAmount,
    required String title,
    required String body,
    String? profileId,
  }) {
    final resolvedProfileId = profileId ?? _safeCurrentUid();
    if (resolvedProfileId == null) return null;
    return encodeDoseRequest(
      DoseLogRequest(
        medicineId: medicineId,
        scheduleId: doseScheduleId(medicineId, at),
        profileId: resolvedProfileId,
        scheduledAt: at,
        doseAmount: doseAmount,
        loggedBy: resolvedProfileId,
        notificationTitle: title,
        notificationBody: body,
      ),
    );
  }

  String? _safeCurrentUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cancelMedicine(String medicineId) async {
    final ids = <int>{...?_ids.remove(medicineId)};
    // Resolve IDs from the stored payload too, so edits after process restart
    // can cancel notifications whose IDs are no longer in this instance map.
    final pending = await plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (ExpiryWarning.isExpiryPayload(request.payload)) continue;
      final first = request.payload?.split('|').first;
      final payloadMedicineId =
          first == null ? null : Uri.decodeComponent(first);
      if (payloadMedicineId == medicineId) ids.add(request.id);
    }
    for (final id in ids) {
      await plugin.cancel(id);
    }
  }

  @override
  Future<void> cancelAll() async {
    await plugin.cancelAll();
    _ids.clear();
  }

  @override
  Future<void> cancelNotification({
    required String medicineId,
    required DateTime at,
  }) async {
    final regularId = stableRegularId(medicineId, at);
    final snoozeId = stableSnoozeId(medicineId, at);
    await plugin.cancel(regularId);
    await plugin.cancel(snoozeId);
    final ids = _ids[medicineId];
    if (ids == null) return;
    ids.remove(regularId);
    ids.remove(snoozeId);
    if (ids.isEmpty) _ids.remove(medicineId);
  }

  @override
  Future<void> pauseMedicine(
    String medicineId, {
    required DateTime from,
    DateTime? resumeAt,
  }) async {
    await cancelMedicine(medicineId);
  }

  @override
  Future<void> resumeMedicine(
    Medicine medicine, {
    required DateTime from,
  }) async {
    await replaceFutureReminders(medicine, from: from);
  }

  @override
  Future<void> replaceFutureReminders(
    Medicine medicine, {
    required DateTime from,
  }) async {
    if (medicine.remindersPaused || !medicine.alarmEnabled) {
      await cancelMedicine(medicine.id);
      return;
    }
    final dates = <DateTime>[];
    for (int i = 0; i < 30; i++) {
      final DateTime day = DateTime(from.year, from.month, from.day + i);
      if (!medicine.isScheduleActiveAt(day) ||
          !medicine.reminderDays.contains(day.weekday - 1)) {
        continue;
      }
      for (final String time in medicine.reminderTimes.toSet()) {
        final List<String> parts = time.split(':');
        if (parts.length != 2) continue;
        final int? hour = int.tryParse(parts[0]);
        final int? minute = int.tryParse(parts[1]);
        if (hour == null || minute == null || hour > 23 || minute > 59) {
          continue;
        }
        final DateTime candidate = DateTime(
          day.year,
          day.month,
          day.day,
          hour,
          minute,
        );
        if (candidate.isAfter(from)) {
          dates.add(candidate);
        }
      }
    }
    dates.sort();
    await replaceSchedule(
      medicineId: medicine.id,
      title: medicine.name,
      body: medicine.doseInstruction ?? medicine.strength,
      dates: dates,
      doseAmount: medicine.doseAmount,
    );
  }
}
