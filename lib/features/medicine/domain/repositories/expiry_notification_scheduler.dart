import '../models/expiry_warning.dart';

abstract interface class ExpiryNotificationScheduler {
  /// Replaces expiry alerts only. Dose reminders use their own identifiers.
  Future<void> replaceExpiryWarnings(List<ExpiryWarning> warnings);
}
