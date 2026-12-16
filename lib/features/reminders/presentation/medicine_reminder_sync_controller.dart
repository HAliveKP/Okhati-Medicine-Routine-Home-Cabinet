import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../../medicine/domain/models/medicine.dart';
import '../../medicine/domain/repositories/medicine_repository.dart';
import '../data/medicine_reminder_notification_service.dart';

/// Keeps scheduled OS notifications aligned with the signed-in user's cabinet.
class MedicineReminderSyncController with WidgetsBindingObserver {
  MedicineReminderSyncController({
    required MedicineRepository medicines,
    required FirebaseAuth auth,
    required MedicineReminderNotificationService notifications,
    required DateTime Function() now,
    required String Function() notificationTitle,
    required bool Function() alarmSoundEnabled,
  })  : _medicines = medicines,
        _auth = auth,
        _notifications = notifications,
        _now = now,
        _notificationTitle = notificationTitle,
        _alarmSoundEnabled = alarmSoundEnabled;

  final MedicineRepository _medicines;
  final FirebaseAuth _auth;
  final MedicineReminderNotificationService _notifications;
  final DateTime Function() _now;
  final String Function() _notificationTitle;
  final bool Function() _alarmSoundEnabled;
  StreamSubscription<List<Medicine>>? _subscription;
  Future<void> _syncQueue = Future<void>.value();

  Future<void> start() async {
    await _notifications.initialize();
    WidgetsBinding.instance.addObserver(this);
    await _subscription?.cancel();
    _subscription = _medicines.watchMedicines().listen(
      _onMedicinesChanged,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Medicine reminder sync could not read the cabinet: $error');
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshFromRepository());
    }
  }

  Future<bool> requestPermissions() => _notifications.requestPermissions();

  Future<void> refresh() async {
    await _refreshFromRepository();
    await _syncQueue;
  }

  void _onMedicinesChanged(List<Medicine> medicines) {
    final String? userId = _auth.currentUser?.uid;
    _syncQueue = _syncQueue.then((_) async {
      // Ignore a queued snapshot if the signed-in account changed while it
      // waited behind a previous notification reconciliation.
      if (userId != _auth.currentUser?.uid) return;
      try {
        await _notifications.synchronize(
          userId: userId,
          medicines: medicines,
          now: _now(),
          notificationTitle: _notificationTitle(),
          alarmSoundEnabled: _alarmSoundEnabled(),
        );
      } on Object catch (error, stackTrace) {
        debugPrint('Medicine reminders could not be synchronized: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    });
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _refreshFromRepository() async {
    try {
      final List<Medicine> medicines = await _medicines.listMedicines();
      _onMedicinesChanged(medicines);
    } on Object catch (error, stackTrace) {
      debugPrint('Medicine reminders could not refresh on app resume: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
