import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/settings/domain/quiet_window.dart';
import 'package:okhati/core/settings/domain/app_preferences.dart';
import 'package:okhati/features/reminders/data/notification_appearance.dart';

void main() {
  test('US13 quiet hours cross midnight and exclude the end', () {
    bool quiet(int hour, int minute) =>
        QuietWindow.contains(DateTime(2026, 1, 1, hour, minute), 1320, 420);
    expect(quiet(21, 59), isFalse);
    expect(quiet(22, 0), isTrue);
    expect(quiet(0, 30), isTrue);
    expect(quiet(6, 59), isTrue);
    expect(quiet(7, 0), isFalse);
  });
  test('US13 daytime and equal endpoints', () {
    expect(QuietWindow.contains(DateTime(2026, 1, 1, 12), 600, 840), isTrue);
    expect(QuietWindow.contains(DateTime(2026, 1, 1, 12), 600, 600), isFalse);
  });
  test('US13 quiet hours use a separate silent channel', () {
    const prefs = AppPreferences(
      quietHoursEnabled: true,
      notificationStyle: NotificationStyle.sound,
    );
    final quiet =
        NotificationAppearance.forTime(DateTime(2026, 1, 1, 23), prefs);
    final loud =
        NotificationAppearance.forTime(DateTime(2026, 1, 1, 12), prefs);
    expect(quiet.playSound, isFalse);
    expect(quiet.enableVibration, isFalse);
    expect(quiet.channelId, isNot(loud.channelId));
    expect(loud.playSound, isTrue);
  });
}
