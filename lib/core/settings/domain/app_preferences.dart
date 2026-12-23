import 'package:flutter/widgets.dart';

class AppPreferences {
  const AppPreferences({
    this.languageCode = 'en',
    this.textScale = 1,
    this.highContrast = false,
    this.alarmSoundEnabled = true,
    this.expiryWarningDays = 30,
  });
  final String languageCode;
  final double textScale;
  final bool highContrast;
  final bool alarmSoundEnabled;
  final int expiryWarningDays;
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
