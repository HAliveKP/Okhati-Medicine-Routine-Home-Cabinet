import 'package:flutter/widgets.dart';

class AppPreferences {
  const AppPreferences({
    this.languageCode = 'en',
    this.textScale = 1,
    this.highContrast = false,
    this.alarmSoundEnabled = true,
  });
  final String languageCode;
  final double textScale;
  final bool highContrast;
  final bool alarmSoundEnabled;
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
