import 'medicine.dart';

enum ExpiryWarningKind { soon, expired }

class ExpiryWarning {
  const ExpiryWarning(this.medicineId, this.name, this.kind, this.at, this.key);

  final String medicineId;
  final String name;
  final ExpiryWarningKind kind;
  final DateTime at;
  final String key;

  static const payloadPrefix = 'expiry|';
  static bool isExpiryPayload(String? payload) =>
      payload?.startsWith(payloadPrefix) == true;
}

/// Plans local alerts at 09:00 on the first warning day and the day after expiry.
List<ExpiryWarning> planExpiryWarnings(
  Iterable<Medicine> medicines, {
  required DateTime now,
  int warningDays = 30,
}) {
  final warnings = <ExpiryWarning>[];
  for (final medicine in medicines) {
    final expiry = medicine.expiryDate;
    final expiryDay = DateTime(expiry.year, expiry.month, expiry.day);
    final firstDay =
        DateTime(expiry.year, expiry.month, expiry.day - warningDays);
    var warningAt = DateTime(firstDay.year, firstDay.month, firstDay.day, 9);
    final expiredAt =
        DateTime(expiryDay.year, expiryDay.month, expiryDay.day + 1, 9);
    if (!warningAt.isAfter(now) && now.isBefore(expiredAt)) {
      warningAt = DateTime(now.year, now.month, now.day, 9);
      if (!warningAt.isAfter(now)) {
        warningAt = DateTime(now.year, now.month, now.day + 1, 9);
      }
    }
    final key =
        '${medicine.id}.${expiryDay.year}-${expiryDay.month}-${expiryDay.day}.$warningDays';
    if (warningAt.isAfter(now) && warningAt.isBefore(expiredAt)) {
      warnings.add(
        ExpiryWarning(
          medicine.id,
          medicine.name,
          ExpiryWarningKind.soon,
          warningAt,
          '$key.soon',
        ),
      );
    }
    if (expiredAt.isAfter(now)) {
      warnings.add(
        ExpiryWarning(
          medicine.id,
          medicine.name,
          ExpiryWarningKind.expired,
          expiredAt,
          '$key.expired',
        ),
      );
    }
  }
  return warnings..sort((a, b) => a.at.compareTo(b.at));
}
