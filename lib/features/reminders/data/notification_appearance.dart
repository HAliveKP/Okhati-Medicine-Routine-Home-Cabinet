import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/settings/domain/app_preferences.dart';
import '../../../core/settings/domain/quiet_window.dart';

abstract final class NotificationAppearance {
  static AndroidNotificationDetails forTime(
    DateTime at,
    AppPreferences preferences, {
    List<AndroidNotificationAction>? actions,
    String? channelPrefix,
  }) {
    final quiet = preferences.quietHoursEnabled &&
        QuietWindow.contains(
          at,
          preferences.quietStartMinutes,
          preferences.quietEndMinutes,
        );
    final style =
        quiet ? NotificationStyle.silent : preferences.notificationStyle;
    return AndroidNotificationDetails(
      channelPrefix != null
          ? '${channelPrefix}_${style.name}'
          : switch (style) {
              NotificationStyle.sound => 'medicine_reminders',
              NotificationStyle.vibrate => 'medicine_reminders_vibrate',
              NotificationStyle.silent => 'medicine_reminders_silent',
            },
      'Medicine reminders',
      channelDescription: 'Scheduled medicine reminders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: style == NotificationStyle.sound,
      enableVibration: style != NotificationStyle.silent,
      actions: actions,
    );
  }
}
