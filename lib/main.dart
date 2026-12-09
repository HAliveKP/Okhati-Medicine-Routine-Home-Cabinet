import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'dart:async';

import './app.dart';
import './core/di/providers.dart';
import './core/utils/clock.dart';
import './firebase_options.dart';
import './features/auth/data/firebase_authentication_repository.dart';
import './features/auth/presentation/viewmodels/auth_view_model.dart';
import './features/history/data/firebase_history_summary_repository.dart';
import './features/history/presentation/history_provider.dart' as dose_history;
import './features/history/presentation/viewmodels/history_view_model.dart';
import './core/settings/data/shared_preferences_app_preferences_repository.dart';
import './features/reminders/domain/repositories/notification_scheduler.dart';
import './features/reminders/data/local_notification_scheduler.dart';
import './features/medicine/domain/models/medicine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Firestore offline persistence: medicines, schedules and dose logs keep
  // working offline and sync later when the connection returns.
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));
  final preferences = await SharedPreferences.getInstance();
  final appPreferences =
      await SharedPreferencesAppPreferencesRepository(preferences).load();
  final notifications = FlutterLocalNotificationsPlugin();
  await notifications.initialize(const InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  ));
  runApp(
    ProviderScope(
      overrides: [
        appPreferencesRepositoryProvider.overrideWithValue(
          SharedPreferencesAppPreferencesRepository(preferences),
        ),
        localeProvider.overrideWith((ref) => appPreferences.locale),
        textScaleProvider.overrideWith((ref) => appPreferences.textScale),
        highContrastProvider.overrideWith((ref) => appPreferences.highContrast),
        notificationSchedulerProvider.overrideWithValue(
          LocalNotificationScheduler(notifications, const RealClock()),
        ),
        authRepositoryProvider.overrideWith(
          (ref) => FirebaseAuthenticationRepository(),
        ),
        historySummaryRepositoryProvider.overrideWith(
          (ref) => FirebaseHistorySummaryRepository(
            doseHistoryRepository:
                ref.watch(dose_history.historyRepositoryProvider),
            medicineRepository: ref.watch(medicineRepositoryProvider),
          ),
        ),
      ],
      child: _NotificationBootstrap(notifications: notifications),
    ),
  );
}

class _NotificationBootstrap extends ConsumerStatefulWidget {
  const _NotificationBootstrap({required this.notifications});
  final FlutterLocalNotificationsPlugin notifications;

  @override
  ConsumerState<_NotificationBootstrap> createState() =>
      _NotificationBootstrapState();
}

class _NotificationBootstrapState extends ConsumerState<_NotificationBootstrap> {
  @override
  void initState() {
    super.initState();
    unawaited(_restoreSchedules());
  }

  Future<void> _restoreSchedules() async {
    final scheduler = ref.read(notificationSchedulerProvider);
    try {
      await scheduler.initialize();
      final medicines =
          await ref.read(medicineRepositoryProvider).listMedicines();
      final clock = ref.read(clockProvider);
      final now = clock.now();
      final schedules = medicines
          .where((medicine) => !medicine.remindersPaused)
          .map((medicine) => MedicineSchedule(
                id: medicine.id,
                title: medicine.name,
                body: medicine.doseInstruction ?? medicine.strength,
                dates: _futureDates(medicine, now),
              ))
          .toList(growable: false);
      await scheduler.rescheduleAll(schedules);
    } catch (_) {
      // Permission and offline failures are retried when the user edits reminders.
    }
  }

  @override
  Widget build(BuildContext context) => const OkhatiApp();
}

List<DateTime> _futureDates(Medicine medicine, DateTime now) {
  if (medicine.remindersPaused) return const [];
  final dates = <DateTime>[];
  for (var offset = 0; offset < 365; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    if (!medicine.isScheduleActiveAt(day) ||
        !medicine.reminderDays.contains(day.weekday - 1)) continue;
    for (final time in medicine.reminderTimes) {
      final parts = time.split(':');
      if (parts.length != 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null || hour > 23 || minute > 59) continue;
      final at = DateTime(day.year, day.month, day.day, hour, minute);
      if (at.isAfter(now)) dates.add(at);
    }
  }
  return dates;
}
