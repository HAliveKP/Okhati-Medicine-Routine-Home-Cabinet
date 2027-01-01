import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/models/expiry_warning.dart';
import '../domain/repositories/expiry_notification_scheduler.dart';
import '../../../core/settings/domain/app_preferences.dart';
import '../../reminders/data/notification_appearance.dart';

typedef ExpiryNotificationText = Future<(String, String)> Function(
  ExpiryWarning warning,
);

class LocalExpiryNotificationScheduler implements ExpiryNotificationScheduler {
  LocalExpiryNotificationScheduler(
    this.plugin,
    this.text,
    this.preferences, {
    this.loadPreferences,
  });

  final FlutterLocalNotificationsPlugin plugin;
  final ExpiryNotificationText text;
  final SharedPreferences preferences;
  final Future<AppPreferences> Function()? loadPreferences;

  @override
  Future<void> replaceExpiryWarnings(List<ExpiryWarning> warnings) async {
    final pending = await plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (ExpiryWarning.isExpiryPayload(request.payload)) {
        final key = Uri.decodeComponent(request.payload!.split('|').last);
        final marker = 'expiryAlert.$key';
        final scheduled = preferences.getInt(marker);
        if (scheduled != null &&
            scheduled > DateTime.now().millisecondsSinceEpoch) {
          await preferences.remove(marker);
        }
        await plugin.cancel(request.id);
      }
    }
    for (final warning in warnings) {
      final marker = 'expiryAlert.${warning.key}';
      final scheduled = preferences.getInt(marker);
      if (scheduled != null &&
          scheduled <= DateTime.now().millisecondsSinceEpoch) {
        continue;
      }
      final labels = await text(warning);
      final settings = await loadPreferences?.call() ?? const AppPreferences();
      final payload =
          '${ExpiryWarning.payloadPrefix}${warning.medicineId}|${warning.kind.name}|${Uri.encodeComponent(warning.key)}';
      // Negative IDs keep these alerts separate from dose notification IDs.
      var hash = 0x811c9dc5;
      for (final unit in payload.codeUnits) {
        hash = ((hash ^ unit) * 0x01000193) & 0x3fffffff;
      }
      await plugin.zonedSchedule(
        -1 - hash,
        labels.$1,
        labels.$2,
        tz.TZDateTime.from(warning.at, tz.local),
        NotificationDetails(
          android: NotificationAppearance.forTime(
            warning.at,
            settings,
            channelPrefix: 'medicine_expiry',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
      await preferences.setInt(marker, warning.at.millisecondsSinceEpoch);
    }
  }
}
