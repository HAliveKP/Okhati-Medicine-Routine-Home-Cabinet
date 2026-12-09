import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/history/presentation/history_provider.dart';
import '../../features/medicine/data/firebase_medicine_repository.dart';
import '../utils/clock.dart';
import '../../features/medicine/domain/repositories/medicine_repository.dart';
import '../../features/today/data/firebase_today_repository.dart';
import '../../features/today/domain/repositories/today_repository.dart';
import '../settings/domain/app_preferences.dart';
import '../../features/reminders/domain/repositories/notification_scheduler.dart';
import '../../features/reminders/data/local_notification_scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Provides the app clock. Tests override with [FakeClock] via
/// `container.overrides` so status logic stays deterministic.
final clockProvider = Provider<Clock>((ref) => const RealClock());

/// App language. Settings writes to this provider.
final appPreferencesRepositoryProvider = Provider<AppPreferencesRepository>(
  (ref) => MemoryAppPreferencesRepository(),
);
final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => LocalNotificationScheduler(
    FlutterLocalNotificationsPlugin(),
    ref.watch(clockProvider),
  ),
);
final localeProvider = StateProvider<Locale>((ref) => const Locale('en'));

/// Text scale factor (1.0 = normal, 1.5 = 150%). Settings writes to this.
final textScaleProvider = StateProvider<double>((ref) => 1.0);
final highContrastProvider = StateProvider<bool>((ref) => false);

/// App-wide settings actions. Views call these; no view writes provider state.
class AppSettingsController {
  AppSettingsController(this._ref);

  final Ref _ref;
  Future<void> _persist() async {
    await _ref.read(appPreferencesRepositoryProvider).save(AppPreferences(
      languageCode: _ref.read(localeProvider).languageCode,
      textScale: _ref.read(textScaleProvider),
      highContrast: _ref.read(highContrastProvider),
    ));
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
}

final appSettingsControllerProvider = Provider<AppSettingsController>(
  (ref) => AppSettingsController(ref),
);

/// Each signed-in user's medicine cabinet is stored in their Firestore record.
final medicineRepositoryProvider = Provider<MedicineRepository>(
  (ref) => FirebaseMedicineRepository(clock: ref.watch(clockProvider)),
);

/// Today repository binding.
final todayRepositoryProvider = Provider<TodayRepository>((ref) {
  return FirebaseTodayRepository(
    clock: ref.watch(clockProvider),
    medicineRepository: ref.watch(medicineRepositoryProvider),
    doseHistoryRepository: ref.watch(historyRepositoryProvider),
  );
});
