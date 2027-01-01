import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/app_routes.dart';

final familyMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Push registration is scoped to the current signed-in account.
final familyMessagingProvider = Provider<void>((ref) {
  final uid = ref.watch(authUserProvider).valueOrNull?.uid;
  if (uid == null ||
      kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  final messaging = FirebaseMessaging.instance;
  StreamSubscription<String>? tokenSubscription;
  StreamSubscription<RemoteMessage>? foreground;
  StreamSubscription<RemoteMessage>? opened;
  bool disposed = false;

  Future<void> register(String token) async {
    if (disposed ||
        FirebaseAuth.instance.currentUser?.uid != uid ||
        token.contains('/')) {
      return;
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('pushTokens')
        .doc(token)
        .set({'token': token, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> start() async {
    try {
      final settings = await messaging.getNotificationSettings();
      if (disposed ||
          (settings.authorizationStatus != AuthorizationStatus.authorized &&
              settings.authorizationStatus !=
                  AuthorizationStatus.provisional)) {
        return;
      }
      final token = await messaging.getToken();
      if (token != null) await register(token);
      if (disposed) return;
      tokenSubscription = messaging.onTokenRefresh.listen((value) {
        unawaited(register(value).catchError((Object _) {}));
      });
      void open(RemoteMessage message) {
        if (!disposed && message.data['type'] == 'family_alert') {
          ref.read(appRouterProvider).go(AppRoutes.familyAlerts);
        }
      }

      foreground = FirebaseMessaging.onMessage.listen((message) {
        if (message.data['type'] != 'family_alert') return;
        familyMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              message.notification?.body ?? 'A family alert is available.',
            ),
            action:
                SnackBarAction(label: 'View', onPressed: () => open(message)),
          ),
        );
      });
      opened = FirebaseMessaging.onMessageOpenedApp.listen(open);
      final initial = await messaging.getInitialMessage();
      if (initial != null) open(initial);
    } catch (_) {
      // Messaging is optional on devices without a configured push service.
    }
  }

  unawaited(start());
  ref.onDispose(() {
    disposed = true;
    unawaited(tokenSubscription?.cancel());
    unawaited(foreground?.cancel());
    unawaited(opened?.cancel());
  });
});

/// Remove this device's token while the user is still authenticated.
Future<void> unregisterFamilyPushToken() async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  try {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final token = await FirebaseMessaging.instance
        .getToken()
        .timeout(const Duration(seconds: 3));
    if (uid != null && token != null && !token.contains('/')) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('pushTokens')
          .doc(token)
          .delete()
          .timeout(const Duration(seconds: 3));
    }
    await FirebaseMessaging.instance
        .deleteToken()
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    // Sign-out must still work if the push service is unavailable.
  }
}
