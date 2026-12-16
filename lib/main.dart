import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import './app.dart';
import './core/di/providers.dart';
import './core/utils/clock.dart';
import './firebase_options.dart';
import './features/auth/data/firebase_authentication_repository.dart';
import './features/auth/presentation/viewmodels/auth_view_model.dart';
import './features/history/data/firebase_history_summary_repository.dart';
import './features/history/domain/models/dose_log.dart' as history_models;
import './features/history/presentation/history_provider.dart' as dose_history;
import './features/history/presentation/viewmodels/history_view_model.dart';
import './core/settings/data/shared_preferences_app_preferences_repository.dart';
import './core/l10n/app_localizations.dart';
import './core/l10n/app_localizations_en.dart';
import './core/l10n/app_localizations_ne.dart';
import './features/reminders/domain/repositories/notification_scheduler.dart';
import './features/reminders/data/local_notification_scheduler.dart';
import './features/reminders/data/medicine_reminder_notification_service.dart';
import './features/reminders/presentation/medicine_reminder_sync_controller.dart';
import './features/reminders/data/firebase_dose_action_repository.dart';
import './features/reminders/presentation/reminder_action_handler.dart';
import './features/reminders/domain/models/dose_log_request.dart';
import './features/medicine/domain/models/medicine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Firestore offline persistence: medicines, schedules and dose logs keep
  // working offline and sync later when the connection returns.
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: true);
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));
  final preferences = await SharedPreferences.getInstance();
  final appPreferences =
      await SharedPreferencesAppPreferencesRepository(preferences).load();
  final notifications = FlutterLocalNotificationsPlugin();
  final settings = const InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  );
  final preferencesRepository =
      SharedPreferencesAppPreferencesRepository(preferences);
  final scheduler = LocalNotificationScheduler(
    notifications,
    const RealClock(),
    actionLabels: () async {
      final saved = await preferencesRepository.load();
      final labels = await AppLocalizations.delegate.load(saved.locale);
      return (labels.doseActionTaken, labels.commonSkip);
    },
  );
  final actionHandler = ReminderActionHandler(
    FirebaseDoseActionRepository(),
    scheduler,
  );
  await notifications.initialize(
    settings,
    onDidReceiveNotificationResponse: (response) =>
        unawaited(_handleNotificationAction(response, actionHandler)),
    onDidReceiveBackgroundNotificationResponse:
        notificationActionBackgroundCallback,
  );
  runApp(
    ProviderScope(
      overrides: [
        appPreferencesRepositoryProvider.overrideWithValue(
          preferencesRepository,
        ),
        sharedPreferencesProvider.overrideWithValue(preferences),
        localeProvider.overrideWith((ref) => appPreferences.locale),
        textScaleProvider.overrideWith((ref) => appPreferences.textScale),
        highContrastProvider.overrideWith((ref) => appPreferences.highContrast),
        notificationSchedulerProvider.overrideWithValue(
          scheduler,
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
        medicineReminderSyncControllerProvider.overrideWith((ref) {
          final MedicineReminderSyncController controller =
              MedicineReminderSyncController(
            medicines: ref.watch(medicineRepositoryProvider),
            auth: FirebaseAuth.instance,
            notifications: MedicineReminderNotificationService(),
            now: () => const RealClock().now(),
            notificationTitle: () =>
                ref.read(localeProvider).languageCode == 'ne'
                    ? AppLocalizationsNe().alarmTitle
                    : AppLocalizationsEn().alarmTitle,
          );
          unawaited(controller.start());
          ref.onDispose(() => unawaited(controller.dispose()));
          return controller;
        }),
      ],
      child: _NotificationBootstrap(notifications: notifications),
    ),
  );
}

Future<void> _handleNotificationAction(
  NotificationResponse response,
  ReminderActionHandler handler,
) async {
  final action = response.actionId;
  if (action != 'taken' && action != 'skip') return;
  try {
    await handler.handle(action: action!, payload: response.payload);
  } catch (_) {
    // Leave the action retryable if Firestore or stock validation fails.
  }
}

@pragma('vm:entry-point')
Future<void> notificationActionBackgroundCallback(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  final notifications = FlutterLocalNotificationsPlugin();
  await notifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ),
  );
  final scheduler =
      LocalNotificationScheduler(notifications, const RealClock());
  final handler = ReminderActionHandler(
    FirebaseDoseActionRepository(),
    scheduler,
  );
  await _handleNotificationAction(response, handler);
}

class _NotificationBootstrap extends ConsumerStatefulWidget {
  const _NotificationBootstrap({required this.notifications});
  final FlutterLocalNotificationsPlugin notifications;

  @override
  ConsumerState<_NotificationBootstrap> createState() =>
      _NotificationBootstrapState();
}

class _NotificationBootstrapState
    extends ConsumerState<_NotificationBootstrap> {
  @override
  void initState() {
    super.initState();
    unawaited(_restoreSchedules());
  }

  Future<void> _restoreSchedules() async {
    final scheduler = ref.read(notificationSchedulerProvider);
    try {
      await scheduler.initialize();
      final repository = ref.read(medicineRepositoryProvider);
      final medicines = await repository.listMedicines();
      final clock = ref.read(clockProvider);
      final now = clock.now();
      final profileId = FirebaseAuth.instance.currentUser?.uid;
      final loggedDoseIds = <String>{};
      if (profileId != null) {
        final dayStart = DateTime(now.year, now.month, now.day);
        final logs =
            await ref.read(dose_history.historyRepositoryProvider).getDoseLogs(
                  profileId,
                  dayStart,
                  dayStart.add(const Duration(days: 1)).subtract(
                        const Duration(microseconds: 1),
                      ),
                );
        loggedDoseIds.addAll(
          logs
              .where((log) =>
                  log.status == history_models.DoseStatus.taken ||
                  log.status == history_models.DoseStatus.skipped)
              .map((log) => log.doseId)
              .whereType<String>(),
        );
      }
      final schedules = <MedicineSchedule>[];
      for (var medicine in medicines) {
        if (medicine.remindersPaused) {
          final resumeAt = medicine.remindersResumeAt;
          if (resumeAt == null || now.isBefore(resumeAt)) continue;
          medicine = medicine.copyWith(
            remindersPaused: false,
            clearRemindersResumeAt: true,
          );
          await repository.updateMedicine(medicine);
        }
        schedules.add(
          MedicineSchedule(
            id: medicine.id,
            title: medicine.name,
            body: medicine.doseInstruction ?? medicine.strength,
            dates: _futureDates(medicine, now)
                .where((date) =>
                    !loggedDoseIds.contains(_doseId(medicine.id, date)))
                .toList(growable: false),
          ),
        );
      }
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

String _doseId(String medicineId, DateTime at) =>
    doseScheduleId(medicineId, at);
