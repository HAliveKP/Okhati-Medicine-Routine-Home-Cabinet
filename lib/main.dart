import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import './app.dart';
import './core/di/providers.dart';
import './core/l10n/app_localizations.dart';
import './core/router/app_router.dart';
import './core/router/app_routes.dart';
import './core/settings/data/shared_preferences_app_preferences_repository.dart';
import './core/utils/clock.dart';
import './features/auth/data/firebase_authentication_repository.dart';
import './features/auth/presentation/viewmodels/auth_view_model.dart';
import './features/history/data/firebase_history_summary_repository.dart';
import './features/family/presentation/active_profile_provider.dart';
import './features/history/presentation/history_provider.dart' as dose_history;
import './features/history/presentation/viewmodels/history_view_model.dart';
import './features/medicine/data/local_expiry_notification_scheduler.dart';
import './features/medicine/domain/models/expiry_warning.dart';
import './features/reminders/data/firebase_dose_action_repository.dart';
import './features/reminders/data/local_notification_scheduler.dart';
import './features/reminders/presentation/medicine_reminder_sync_controller.dart';
import './features/reminders/presentation/reminder_action_handler.dart';
import './firebase_options.dart';

Future<void> _configureTimeZone() async {
  tzdata.initializeTimeZones();
  String locationName = 'Asia/Kathmandu';
  try {
    const channel = MethodChannel('okhati/device_time_zone');
    final String? deviceZone =
        await channel.invokeMethod<String>('getLocalTimeZone');
    if (deviceZone != null && deviceZone.isNotEmpty) {
      locationName = deviceZone;
    }
  } catch (_) {
    // Background isolates or non-Android targets fall back cleanly.
  }
  try {
    tz.setLocalLocation(tz.getLocation(locationName));
  } catch (_) {
    tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));
  }
}

NotificationActionLabels _actionLabelsFor(
  SharedPreferencesAppPreferencesRepository preferencesRepository,
) =>
    () async {
      final saved = await preferencesRepository.load();
      final labels = await AppLocalizations.delegate.load(saved.locale);
      return (labels.doseActionTaken, labels.doseSnooze, labels.commonSkip);
    };

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  const bool useFirebaseEmulators =
      bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  if (kDebugMode && useFirebaseEmulators) {
    final String host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  }
  // Firestore offline persistence: medicines, schedules and dose logs keep
  // working offline and sync later when the connection returns.
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: true);
  await _configureTimeZone();
  final preferences = await SharedPreferences.getInstance();
  final preferencesRepository =
      SharedPreferencesAppPreferencesRepository(preferences);
  final appPreferences = await preferencesRepository.load();
  final notifications = FlutterLocalNotificationsPlugin();
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  );
  final scheduler = LocalNotificationScheduler(
    notifications,
    const RealClock(),
    actionLabels: _actionLabelsFor(preferencesRepository),
    loadPreferences: preferencesRepository.load,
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
  final launchDetails = await notifications.getNotificationAppLaunchDetails();
  final initialResponse = launchDetails?.didNotificationLaunchApp == true
      ? launchDetails?.notificationResponse
      : null;
  runApp(
    ProviderScope(
      overrides: [
        appPreferencesRepositoryProvider.overrideWithValue(
          preferencesRepository,
        ),
        sharedPreferencesProvider.overrideWithValue(preferences),
        notificationPreferencesProvider.overrideWith((ref) => appPreferences),
        localeProvider.overrideWith((ref) => appPreferences.locale),
        textScaleProvider.overrideWith((ref) => appPreferences.textScale),
        highContrastProvider.overrideWith((ref) => appPreferences.highContrast),
        expiryWarningDaysProvider.overrideWith(
          (ref) => appPreferences.expiryWarningDays,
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
            profile: ref.watch(activeProfileProvider),
          ),
        ),
        medicineReminderSyncControllerProvider.overrideWith((ref) {
          final MedicineReminderSyncController controller =
              MedicineReminderSyncController(
            medicines: ref.watch(ownMedicineRepositoryProvider),
            doseHistory: ref.watch(ownHistoryRepositoryProvider),
            auth: FirebaseAuth.instance,
            scheduler: scheduler,
            now: () => const RealClock().now(),
            warningDays: ref.watch(expiryWarningDaysProvider),
            expiryScheduler: LocalExpiryNotificationScheduler(
              notifications,
              (warning) async {
                final saved = await preferencesRepository.load();
                final labels =
                    await AppLocalizations.delegate.load(saved.locale);
                return (
                  warning.kind == ExpiryWarningKind.soon
                      ? labels.expiryWarningSoon
                      : labels.expiryWarningExpired,
                  warning.name,
                );
              },
              preferences,
              loadPreferences: preferencesRepository.load,
            ),
          );
          unawaited(controller.start());
          ref.onDispose(() => unawaited(controller.dispose()));
          return controller;
        }),
      ],
      child: _NotificationBootstrap(initialResponse: initialResponse),
    ),
  );
}

Future<void> _handleNotificationAction(
  NotificationResponse response,
  ReminderActionHandler handler,
) async {
  final action = response.actionId;
  if (action == 'snooze') {
    _queueSnoozeResponse(response);
    return;
  }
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
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {}
  }
  try {
    FirebaseFirestore.instance.settings =
        const Settings(persistenceEnabled: true);
  } catch (_) {}
  await _configureTimeZone();

  NotificationActionLabels? actionLabels;
  try {
    final preferences = await SharedPreferences.getInstance();
    actionLabels = _actionLabelsFor(
      SharedPreferencesAppPreferencesRepository(preferences),
    );
  } catch (_) {}

  final notifications = FlutterLocalNotificationsPlugin();
  await notifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ),
  );
  final scheduler = LocalNotificationScheduler(
    notifications,
    const RealClock(),
    actionLabels: actionLabels,
  );
  final handler = ReminderActionHandler(
    FirebaseDoseActionRepository(),
    scheduler,
  );
  await _handleNotificationAction(response, handler);
}

class _NotificationBootstrap extends ConsumerStatefulWidget {
  const _NotificationBootstrap({required this.initialResponse});
  final NotificationResponse? initialResponse;

  @override
  ConsumerState<_NotificationBootstrap> createState() =>
      _NotificationBootstrapState();
}

class _NotificationBootstrapState
    extends ConsumerState<_NotificationBootstrap> {
  StreamSubscription<NotificationResponse>? _notificationActions;

  @override
  void initState() {
    super.initState();
    _notificationActions = _snoozeResponseController.stream.listen(
      _openSnooze,
    );
    _snoozeResponseListenerReady = true;
    final NotificationResponse? queued =
        _pendingSnoozeResponse ?? widget.initialResponse;
    _pendingSnoozeResponse = null;
    if (queued != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openSnooze(queued));
    }
  }

  void _openSnooze(NotificationResponse response) {
    if (response.actionId == 'taken' || response.actionId == 'skip') return;
    final String? payload = response.payload;
    if (payload == null || payload.isEmpty || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(appRouterProvider).go(AppRoutes.snoozeForPayload(payload));
    });
  }

  @override
  void dispose() {
    _snoozeResponseListenerReady = false;
    unawaited(_notificationActions?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const OkhatiApp();
}

final StreamController<NotificationResponse> _snoozeResponseController =
    StreamController<NotificationResponse>.broadcast();
NotificationResponse? _pendingSnoozeResponse;
bool _snoozeResponseListenerReady = false;

void _queueSnoozeResponse(NotificationResponse response) {
  if (_snoozeResponseListenerReady) {
    _snoozeResponseController.add(response);
  } else {
    _pendingSnoozeResponse = response;
  }
}
