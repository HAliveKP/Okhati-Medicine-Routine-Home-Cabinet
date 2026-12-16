import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:okhati/core/settings/data/shared_preferences_app_preferences_repository.dart';
import 'package:okhati/core/settings/domain/app_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('alarm sound preference defaults on and persists changes', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final SharedPreferencesAppPreferencesRepository repository =
        SharedPreferencesAppPreferencesRepository(preferences);

    expect((await repository.load()).alarmSoundEnabled, isTrue);
    await repository.save(
      const AppPreferences(alarmSoundEnabled: false),
    );

    expect((await repository.load()).alarmSoundEnabled, isFalse);
  });
}
