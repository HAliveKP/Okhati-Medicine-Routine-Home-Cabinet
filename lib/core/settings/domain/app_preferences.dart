import 'package:flutter/widgets.dart';

enum NotificationStyle { sound, vibrate, silent }

class AppPreferences {
  const AppPreferences({
    this.languageCode = 'en',
    this.textScale = 1,
    this.highContrast = false,
    this.alarmSoundEnabled = true,
    this.expiryWarningDays = 30,
    this.quietHoursEnabled = false,
    this.quietStartMinutes = 22 * 60,
    this.quietEndMinutes = 7 * 60,
    this.notificationStyle = NotificationStyle.sound,
    this.disabledMedicineIds = const <String>{},
  });
  final String languageCode;
  final double textScale;
  final bool highContrast;
  final bool alarmSoundEnabled;
  final int expiryWarningDays;
  final bool quietHoursEnabled;
  final int quietStartMinutes;
  final int quietEndMinutes;
  final NotificationStyle notificationStyle;
  final Set<String> disabledMedicineIds;

  AppPreferences copyWith(
          {String? languageCode,
          double? textScale,
          bool? highContrast,
          bool? alarmSoundEnabled,
          int? expiryWarningDays,
          bool? quietHoursEnabled,
          int? quietStartMinutes,
          int? quietEndMinutes,
          NotificationStyle? notificationStyle,
          Set<String>? disabledMedicineIds}) =>
      AppPreferences(
        languageCode: languageCode ?? this.languageCode,
        textScale: textScale ?? this.textScale,
        highContrast: highContrast ?? this.highContrast,
        alarmSoundEnabled: alarmSoundEnabled ?? this.alarmSoundEnabled,
        expiryWarningDays: expiryWarningDays ?? this.expiryWarningDays,
        quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
        quietStartMinutes: quietStartMinutes ?? this.quietStartMinutes,
        quietEndMinutes: quietEndMinutes ?? this.quietEndMinutes,
        notificationStyle: notificationStyle ?? this.notificationStyle,
        disabledMedicineIds: disabledMedicineIds ?? this.disabledMedicineIds,
      );
  static const expiryWarningOptions = <int>[7, 14, 30, 60];
  bool get notificationsEnabled => true;
  Locale get locale => Locale(languageCode);
}

abstract interface class AppPreferencesRepository {
  Future<AppPreferences> load();
  Future<void> save(AppPreferences preferences);
}

class MemoryAppPreferencesRepository implements AppPreferencesRepository {
  MemoryAppPreferencesRepository([this.value = const AppPreferences()]);
  AppPreferences value;
  @override
  Future<AppPreferences> load() async => value;
  @override
  Future<void> save(AppPreferences preferences) async => value = preferences;
}
