import 'package:shared_preferences/shared_preferences.dart';
import '../domain/app_preferences.dart';

class SharedPreferencesAppPreferencesRepository
    implements AppPreferencesRepository {
  SharedPreferencesAppPreferencesRepository(this.preferences);
  final SharedPreferences preferences;
  static const _language = 'app.language';
  static const _scale = 'app.textScale';
  static const _contrast = 'app.highContrast';
  static const _alarmSoundEnabled = 'app.alarmSoundEnabled';

  @override
  Future<AppPreferences> load() async => AppPreferences(
        languageCode: preferences.getString(_language) ?? 'en',
        textScale: preferences.getDouble(_scale) ?? 1,
        highContrast: preferences.getBool(_contrast) ?? false,
        alarmSoundEnabled: preferences.getBool(_alarmSoundEnabled) ?? true,
      );

  @override
  Future<void> save(AppPreferences value) async {
    await preferences.setString(_language, value.languageCode);
    await preferences.setDouble(_scale, value.textScale);
    await preferences.setBool(_contrast, value.highContrast);
    await preferences.setBool(_alarmSoundEnabled, value.alarmSoundEnabled);
  }
}
