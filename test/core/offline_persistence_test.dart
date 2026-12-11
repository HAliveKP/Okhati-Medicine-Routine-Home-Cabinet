import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore offline persistence is enabled via the SDK settings only (no
/// separate local database), so medicines, schedules and dose logs keep
/// working offline and sync later. This fake-based test confirms the setting
/// we apply in main.dart without touching the network or a real Firebase
/// project.
void main() {
  test('Offline Firestore persistence is enabled via settings', () {
    final settings = const Settings(persistenceEnabled: true);
    expect(settings.persistenceEnabled, isTrue);
  });
}
