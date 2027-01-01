import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/history/presentation/history_provider.dart';
import '../../features/family/presentation/active_profile_provider.dart';
import '../../features/history/data/datasources/history_remote_datasource.dart';
import '../../features/history/data/repositories/history_repository_impl.dart';
import '../../features/medicine/data/firebase_medicine_repository.dart';
import '../utils/clock.dart';
import '../../features/medicine/domain/repositories/medicine_repository.dart';
import '../../features/reminders/domain/reminder_scheduler.dart';
import '../../features/today/data/firebase_today_repository.dart';
import '../../features/today/domain/repositories/today_repository.dart';
import '../settings/domain/app_preferences.dart';
import '../settings/data/shared_preferences_app_preferences_repository.dart';
import '../../features/reminders/domain/repositories/notification_scheduler.dart';
import '../../features/reminders/data/local_notification_scheduler.dart';
import '../../features/reminders/data/firebase_dose_action_repository.dart';
import '../../features/reminders/presentation/reminder_action_handler.dart';
import '../../features/reminders/presentation/medicine_reminder_sync_controller.dart';
import '../../features/reminders/data/missed_dose_service.dart';
import '../../features/family/data/firebase_family_live_repository.dart';
import '../../features/family/data/firebase_invite_repository.dart';
import '../../features/family/domain/repositories/family_live_repository.dart';
import '../../features/family/domain/repositories/invite_repository.dart';
import '../../features/family/domain/models/family_live_models.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Provides the app clock. Tests override with [FakeClock] via
/// `container.overrides` so status logic stays deterministic.
final clockProvider = Provider<Clock>((ref) => const RealClock());

/// App language. Settings writes to this provider.
final appPreferencesRepositoryProvider = Provider<AppPreferencesRepository>(
  (ref) => SharedPreferencesAppPreferencesRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError(
    'SharedPreferences must be provided by the app composition root.',
  ),
);
final authUserProvider = StreamProvider<User?>(
  (ref) => FirebaseAuth.instance.authStateChanges(),
);
final localNotificationSchedulerProvider = Provider<LocalNotificationScheduler>(
  (ref) => LocalNotificationScheduler(
    FlutterLocalNotificationsPlugin(),
    ref.watch(clockProvider),
  ),
);
final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => ref.watch(localNotificationSchedulerProvider),
);
final reminderActionHandlerProvider = Provider<ReminderActionHandler>(
  (ref) => ReminderActionHandler(
    FirebaseDoseActionRepository(clock: ref.watch(clockProvider)),
    ref.watch(notificationSchedulerProvider),
    clock: ref.watch(clockProvider),
  ),
);
final localeProvider = StateProvider<Locale>((ref) => const Locale('en'));

/// Text scale factor (1.0 = normal, 1.5 = 150%). Settings writes to this.
final textScaleProvider = StateProvider<double>((ref) => 1.0);
final highContrastProvider = StateProvider<bool>((ref) => false);
final expiryWarningDaysProvider = StateProvider<int>((ref) => 30);
final notificationPreferencesProvider = StateProvider<AppPreferences>(
  (ref) => const AppPreferences(),
);

/// Refresh date-based status when the local calendar day changes.
final expiryDayProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  return Stream<DateTime>.multi((controller) {
    Timer? timer;
    void emit() {
      final now = clock.now();
      controller.add(DateTime(now.year, now.month, now.day));
      final next = DateTime(now.year, now.month, now.day + 1);
      timer = Timer(next.difference(now), emit);
    }

    emit();
    controller.onCancel = () => timer?.cancel();
  });
});
final profileNameProvider = Provider<String>(
  (ref) {
    try {
      return FirebaseAuth.instance.currentUser?.displayName ?? '';
    } on FirebaseException {
      return '';
    } on StateError {
      return '';
    }
  },
);

/// The app entry point overrides this with the live medicine reminder sync.
/// It remains a no-op in isolated widget tests that do not initialize Firebase.
final medicineReminderSyncControllerProvider =
    Provider<MedicineReminderSyncController?>((ref) => null);

/// App-wide settings actions. Views call these; no view writes provider state.
class AppSettingsController {
  AppSettingsController(this._ref);

  final Ref _ref;
  Future<void> _persist() async {
    try {
      final repository = _ref.read(appPreferencesRepositoryProvider);
      final previous = await repository.load();
      await repository.save(
        previous.copyWith(
          languageCode: _ref.read(localeProvider).languageCode,
          textScale: _ref.read(textScaleProvider),
          highContrast: _ref.read(highContrastProvider),
          alarmSoundEnabled: previous.alarmSoundEnabled,
          expiryWarningDays: _ref.read(expiryWarningDaysProvider),
        ),
      );
    } on StateError {
      // The app root supplies SharedPreferences; isolated provider tests may
      // exercise live setting state without platform storage.
    }
  }

  void setLocale(Locale locale) {
    _ref.read(localeProvider.notifier).state = locale;
    unawaited(_persist());
  }

  void toggleLocale() {
    final Locale current = _ref.read(localeProvider);
    setLocale(
      current.languageCode == 'ne' ? const Locale('en') : const Locale('ne'),
    );
  }

  void setTextScale(double scale) {
    _ref.read(textScaleProvider.notifier).state = scale;
    unawaited(_persist());
  }

  void setLargeText(bool enabled) {
    setTextScale(enabled ? 1.25 : 1.0);
  }

  void setHighContrast(bool enabled) {
    _ref.read(highContrastProvider.notifier).state = enabled;
    unawaited(_persist());
  }

  void setExpiryWarningDays(int days) {
    if (!AppPreferences.expiryWarningOptions.contains(days)) return;
    _ref.read(expiryWarningDaysProvider.notifier).state = days;
    unawaited(_persist());
  }

  Future<void> setNotificationPreferences(AppPreferences value) async {
    final repository = _ref.read(appPreferencesRepositoryProvider);
    final previous = await repository.load();
    final updated = previous.copyWith(
      quietHoursEnabled: value.quietHoursEnabled,
      quietStartMinutes: value.quietStartMinutes,
      quietEndMinutes: value.quietEndMinutes,
      notificationStyle: value.notificationStyle,
      disabledMedicineIds: value.disabledMedicineIds,
    );
    await repository.save(updated);
    _ref.read(notificationPreferencesProvider.notifier).state = updated;
    await _ref.read(medicineReminderSyncControllerProvider)?.refresh();
  }
}

final appSettingsControllerProvider = Provider<AppSettingsController>(
  (ref) => AppSettingsController(ref),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => ref.watch(localNotificationSchedulerProvider),
);

/// Each signed-in user's medicine cabinet is stored in their Firestore record.
final medicineRepositoryProvider = Provider<MedicineRepository>(
  (ref) {
    ref.watch(expiryDayProvider);
    return FirebaseMedicineRepository(
      clock: ref.watch(clockProvider),
      warningDays: ref.watch(expiryWarningDaysProvider),
      profile: ref.watch(activeProfileProvider),
    );
  },
);

/// Today repository binding.
final todayRepositoryProvider = Provider<TodayRepository>((ref) {
  return FirebaseTodayRepository(
    clock: ref.watch(clockProvider),
    medicineRepository: ref.watch(medicineRepositoryProvider),
    doseHistoryRepository: ref.watch(historyRepositoryProvider),
    profile: ref.watch(activeProfileProvider),
  );
});

/// Service that checks for and writes missed dose records.
/// Returns null when Firebase is not yet initialized (e.g., in isolated tests).
final ownMedicineRepositoryProvider = Provider<FirebaseMedicineRepository>(
  (ref) => FirebaseMedicineRepository(
    clock: ref.watch(clockProvider),
    warningDays: ref.watch(expiryWarningDaysProvider),
  ),
);

final ownHistoryRepositoryProvider = Provider<HistoryRepositoryImpl>(
  (ref) => HistoryRepositoryImpl(datasource: HistoryRemoteDatasource()),
);

final missedDoseServiceProvider = Provider<MissedDoseService?>((ref) {
  if (ref.watch(activeProfileProvider) != null) return null;
  return MissedDoseService(
    medicineRepository: ref.watch(medicineRepositoryProvider),
    doseHistoryRepository: ref.watch(historyRepositoryProvider),
  );
});

final inviteRepositoryProvider = Provider<InviteRepository>(
  (ref) => FirebaseInviteRepository(),
);

final familyLiveRepositoryProvider = Provider<FamilyLiveRepository>(
  (ref) {
    final clock = ref.watch(clockProvider);
    return FirebaseFamilyLiveRepository(now: clock.now);
  },
);

final familyMembersProvider = StreamProvider<List<FamilyProfile>>(
  (ref) => ref.watch(familyLiveRepositoryProvider).watchMembers(),
);

final memberTodayProvider = StreamProvider.family<MemberTodaySnapshot, String>(
  (ref, String profileId) =>
      ref.watch(familyLiveRepositoryProvider).watchMemberToday(profileId),
);
