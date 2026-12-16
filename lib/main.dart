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
import './features/history/presentation/history_provider.dart' as dose_history;
import './features/history/presentation/viewmodels/history_view_model.dart';
import './core/settings/data/shared_preferences_app_preferences_repository.dart';
import './core/l10n/app_localizations.dart';
import './core/l10n/app_localizations_en.dart';
import './core/l10n/app_localizations_ne.dart';
import './features/reminders/data/local_notification_scheduler.dart';
import './features/reminders/data/firebase_dose_action_repository.dart';
import './features/reminders/presentation/reminder_action_handler.dart';
import './features/reminders/presentation/medicine_reminder_sync_controller.dart';
import './features/reminders/data/medicine_reminder_notification_service.dart';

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
  final reminderNotifications = MedicineReminderNotificationService(
    plugin: notifications,
    pluginAlreadyInitialized: true,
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
        alarmSoundEnabledProvider.overrideWith(
          (ref) => appPreferences.alarmSoundEnabled,
        ),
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
            notifications: reminderNotifications,
            now: () => const RealClock().now(),
            notificationTitle: () =>
                ref.read(localeProvider).languageCode == 'ne'
                    ? AppLocalizationsNe().alarmTitle
                    : AppLocalizationsEn().alarmTitle,
            alarmSoundEnabled: () => ref.read(alarmSoundEnabledProvider),
          );
          ref.listen<bool>(alarmSoundEnabledProvider, (previous, next) {
            if (previous != next) unawaited(controller.refresh());
          });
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
    final controller = ref.read(medicineReminderSyncControllerProvider);
    await controller?.refresh();
  }

  @override
  Widget build(BuildContext context) => const OkhatiApp();
}
