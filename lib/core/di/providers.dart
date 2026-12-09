import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/history/presentation/history_provider.dart';
import '../../features/reminders/presentation/medicine_reminder_sync_controller.dart';
import '../utils/clock.dart';
import '../../features/medicine/data/firebase_medicine_repository.dart';
import '../../features/medicine/domain/repositories/medicine_repository.dart';
import '../../features/reminders/data/mock_reminder_scheduler.dart';
import '../../features/reminders/domain/reminder_scheduler.dart';
import '../../features/today/data/firebase_today_repository.dart';
import '../../features/today/domain/repositories/today_repository.dart';

/// Provides the app clock. Tests override with [FakeClock] via
/// `container.overrides` so status logic stays deterministic.
final clockProvider = Provider<Clock>((ref) => const RealClock());

/// App language. Settings writes to this provider.
final localeProvider = StateProvider<Locale>((ref) => const Locale('en'));

/// Text scale factor (1.0 = normal, 1.5 = 150%). Settings writes to this.
final textScaleProvider = StateProvider<double>((ref) => 1.0);
final highContrastProvider = StateProvider<bool>((ref) => false);

/// The app entry point overrides this with the live medicine reminder sync.
/// It remains a no-op in isolated widget tests that do not initialize Firebase.
final medicineReminderSyncControllerProvider =
    Provider<MedicineReminderSyncController?>((ref) => null);

/// App-wide settings actions. Views call these; no view writes provider state.
class AppSettingsController {
  AppSettingsController(this._ref);

  final Ref _ref;

  void setLocale(Locale locale) =>
      _ref.read(localeProvider.notifier).state = locale;

  void toggleLocale() {
    final Locale current = _ref.read(localeProvider);
    setLocale(
      current.languageCode == 'ne' ? const Locale('en') : const Locale('ne'),
    );
  }

  void setTextScale(double scale) =>
      _ref.read(textScaleProvider.notifier).state = scale;

  void setLargeText(bool enabled) {
    _ref.read(textScaleProvider.notifier).state = enabled ? 1.25 : 1.0;
  }

  void setHighContrast(bool enabled) {
    _ref.read(highContrastProvider.notifier).state = enabled;
  }
}

final appSettingsControllerProvider = Provider<AppSettingsController>(
  (ref) => AppSettingsController(ref),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => MockReminderScheduler(),
);

/// Each signed-in user's medicine cabinet is stored in their Firestore record.
final medicineRepositoryProvider = Provider<MedicineRepository>(
  (ref) => FirebaseMedicineRepository(),
);

/// Today repository binding.
final todayRepositoryProvider = Provider<TodayRepository>((ref) {
  return FirebaseTodayRepository(
    clock: ref.watch(clockProvider),
    medicineRepository: ref.watch(medicineRepositoryProvider),
    doseHistoryRepository: ref.watch(historyRepositoryProvider),
  );
});
