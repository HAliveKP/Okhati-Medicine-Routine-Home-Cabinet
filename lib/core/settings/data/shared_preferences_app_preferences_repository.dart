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
  static const _expiryWarningDays = 'app.expiryWarningDays';
  static const _quietEnabled = 'app.quietEnabled';
  static const _quietStart = 'app.quietStart';
  static const _quietEnd = 'app.quietEnd';
  static const _style = 'app.notificationStyle';
  static const _disabled = 'app.disabledMedicineIds';

  @override
  Future<AppPreferences> load() async => AppPreferences(
        languageCode: preferences.getString(_language) ?? 'en',
        textScale: preferences.getDouble(_scale) ?? 1,
        highContrast: preferences.getBool(_contrast) ?? false,
        alarmSoundEnabled: preferences.getBool(_alarmSoundEnabled) ?? true,
        quietHoursEnabled: preferences.getBool(_quietEnabled) ?? false,
        quietStartMinutes: preferences.getInt(_quietStart) ?? 1320,
        quietEndMinutes: preferences.getInt(_quietEnd) ?? 420,
        notificationStyle: NotificationStyle.values
                .where(
                  (style) => style.name == preferences.getString(_style),
                )
                .firstOrNull ??
            NotificationStyle.sound,
        disabledMedicineIds:
            (preferences.getStringList(_disabled) ?? const <String>[]).toSet(),
        expiryWarningDays: AppPreferences.expiryWarningOptions.contains(
          preferences.getInt(_expiryWarningDays),
        )
            ? preferences.getInt(_expiryWarningDays)!
            : 30,
      );

  @override
  Future<void> save(AppPreferences value) async {
    await preferences.setString(_language, value.languageCode);
    await preferences.setDouble(_scale, value.textScale);
    await preferences.setBool(_contrast, value.highContrast);
    await preferences.setBool(_alarmSoundEnabled, value.alarmSoundEnabled);
    await preferences.setInt(_expiryWarningDays, value.expiryWarningDays);
    await preferences.setBool(_quietEnabled, value.quietHoursEnabled);
    await preferences.setInt(_quietStart, value.quietStartMinutes);
    await preferences.setInt(_quietEnd, value.quietEndMinutes);
    await preferences.setString(_style, value.notificationStyle.name);
    await preferences.setStringList(
      _disabled,
      value.disabledMedicineIds.toList(),
    );
  }
}
