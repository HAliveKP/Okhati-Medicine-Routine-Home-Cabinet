import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/models/expiry_warning.dart';
import '../domain/repositories/expiry_notification_scheduler.dart';

typedef ExpiryNotificationText = Future<(String, String)> Function(
  ExpiryWarning warning,
);

class LocalExpiryNotificationScheduler implements ExpiryNotificationScheduler {
  LocalExpiryNotificationScheduler(this.plugin, this.text);

  final FlutterLocalNotificationsPlugin plugin;
  final ExpiryNotificationText text;

  @override
  Future<void> replaceExpiryWarnings(List<ExpiryWarning> warnings) async {
    final pending = await plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload?.startsWith('expiry|') == true) {
        await plugin.cancel(request.id);
      }
    }
    for (final warning in warnings) {
      final labels = await text(warning);
      final payload = 'expiry|${warning.medicineId}|${warning.kind.name}';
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
          android: AndroidNotificationDetails(
            'medicine_expiry',
            labels.$1,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    }
  }
}
