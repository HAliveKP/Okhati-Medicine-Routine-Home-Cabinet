/// Import this enum instead of redefining it. Pure Dart — no Flutter import.
enum MedicineStatus {
  good,
  due,
  lowStock,
  expiring,
  expired,
  taken,
  missed,
  completed
}

/// Display-ready label ARB key for each status. Keep these in sync with ARB.
extension MedicineStatusLabel on MedicineStatus {
  String get arbKey => switch (this) {
        MedicineStatus.good => 'statusGood',
        MedicineStatus.due => 'statusDue',
        MedicineStatus.lowStock => 'statusLowStock',
        MedicineStatus.expiring => 'statusExpiring',
        MedicineStatus.expired => 'statusExpired',
        MedicineStatus.taken => 'statusTaken',
        MedicineStatus.missed => 'statusMissed',
        MedicineStatus.completed => 'statusCompleted',
      };
}

/// Derives the inventory status from the quantity and expiry date.
///
/// Completed wins over expired, which wins over expiring and low stock.
MedicineStatus statusFor({
  required int quantity,
  required DateTime expiryDate,
  required DateTime now,
  int alertAt = 10,
  int warningDays = 30,
}) {
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime expiryDay = DateTime(
    expiryDate.year,
    expiryDate.month,
    expiryDate.day,
  );
  if (quantity <= 0) return MedicineStatus.completed;
  if (expiryDay.isBefore(today)) return MedicineStatus.expired;
  if (expiryStatus(
          expiryDate: expiryDate, now: now, warningDays: warningDays) ==
      MedicineStatus.expiring) {
    return MedicineStatus.expiring;
  }
  if (quantity <= alertAt) return MedicineStatus.lowStock;
  return MedicineStatus.good;
}

/// Expiry is independent of stock. A date remains usable through that day.
MedicineStatus expiryStatus({
  required DateTime expiryDate,
  required DateTime now,
  int warningDays = 30,
}) {
  final today = DateTime.utc(now.year, now.month, now.day);
  final expiry =
      DateTime.utc(expiryDate.year, expiryDate.month, expiryDate.day);
  final days = expiry.difference(today).inDays;
  if (days < 0) return MedicineStatus.expired;
  if (days <= warningDays) return MedicineStatus.expiring;
  return MedicineStatus.good;
}
