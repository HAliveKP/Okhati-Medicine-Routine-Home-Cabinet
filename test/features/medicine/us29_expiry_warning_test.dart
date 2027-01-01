import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/medicine/domain/models/expiry_warning.dart';
import 'package:okhati/features/medicine/domain/models/medicine.dart';
import 'package:okhati/features/medicine/domain/models/medicine_status.dart';

void main() {
  final now = DateTime(2026, 5, 10, 8);
  test('US29 expiry uses calendar days including today and window boundary',
      () {
    MedicineStatus status(DateTime date, int days) =>
        expiryStatus(expiryDate: date, now: now, warningDays: days);
    expect(status(DateTime(2026, 5, 9), 7), MedicineStatus.expired);
    expect(status(DateTime(2026, 5, 10), 7), MedicineStatus.expiring);
    expect(status(DateTime(2026, 5, 17), 7), MedicineStatus.expiring);
    expect(status(DateTime(2026, 5, 18), 7), MedicineStatus.good);
  });

  test('US29 plans warning and expiry at 09:00 using edited dates', () {
    final medicine = Medicine(
      id: 'm',
      name: 'Test',
      strength: '',
      quantity: 5,
      expiryDate: DateTime(2026, 5, 17),
      status: MedicineStatus.good,
    );
    final warnings = planExpiryWarnings([medicine], now: now, warningDays: 7);
    expect(warnings.map((e) => e.at), [
      DateTime(2026, 5, 10, 9),
      DateTime(2026, 5, 18, 9),
    ]);
    expect(planExpiryWarnings([], now: now), isEmpty);
    expect(
      planExpiryWarnings([medicine], now: DateTime(2026, 5, 18, 10)),
      isEmpty,
    );
  });

  test('US29 catches up when a changed window includes an existing medicine',
      () {
    final medicine = Medicine(
      id: 'm',
      name: 'Test',
      strength: '',
      quantity: 5,
      expiryDate: DateTime(2026, 5, 30),
      status: MedicineStatus.good,
    );
    final warnings = planExpiryWarnings(
      [medicine],
      now: DateTime(2026, 5, 10, 10),
      warningDays: 30,
    );
    expect(warnings.first.kind, ExpiryWarningKind.soon);
    expect(warnings.first.at, DateTime(2026, 5, 11, 9));
    expect(ExpiryWarning.isExpiryPayload('expiry|m|soon'), isTrue);
    expect(ExpiryWarning.isExpiryPayload('m|dose'), isFalse);
  });
}
