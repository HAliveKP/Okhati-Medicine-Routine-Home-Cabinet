import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/family/presentation/views/family_alerts_view.dart';

void main() {
  final today = DateTime(2026, 12, 30, 14);

  test('classifies low stock at the configured threshold', () {
    expect(
      cabinetAlertKinds({'quantity': 4, 'alertAt': 4}, today),
      {FamilyAlertKind.stock},
    );
    expect(cabinetAlertKinds({'quantity': 5, 'alertAt': 4}, today), isEmpty);
    expect(cabinetAlertKinds({'quantity': 10}, today), {FamilyAlertKind.stock});
    expect(cabinetAlertKinds({}, today), isEmpty);
  });

  test('expiry is inclusive of the expiry day and accepts Firestore timestamps',
      () {
    expect(
      cabinetAlertKinds({'expiryDate': DateTime(2026, 12, 30)}, today),
      isEmpty,
    );
    expect(
      cabinetAlertKinds(
        {
          'quantity': 0,
          'expiryDate': Timestamp.fromDate(DateTime(2026, 12, 29, 23, 59)),
        },
        today,
      ),
      {FamilyAlertKind.stock, FamilyAlertKind.expired},
    );
  });
}
