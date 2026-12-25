import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/medicine/domain/medicine_package_parser.dart';

void main() {
  const parser = MedicinePackageParser();

  test('US08 extracts labeled English fields and ignores manufacture date', () {
    final draft = parser.parse('Medicine: Paracetamol\nStrength: 500 mg\n'
        'Form: Tablet\nQuantity: 20\nMFG: 01/2025\nEXP: 05/2028');
    expect(draft.name, 'Paracetamol');
    expect(draft.strength, '500 mg');
    expect(draft.form, 'Tablet');
    expect(draft.quantity, '20');
    expect(draft.expiry, DateTime(2028, 5, 31));
  });

  test('US08 reads Devanagari labels and digits', () {
    final draft = parser.parse('नाम: प्यारासिटामोल\nताकत: ५०० mg\n'
        'रूप: ट्याब्लेट\nपरिमाण: १५\nम्याद: २०२९/०२');
    expect(draft.name, 'प्यारासिटामोल');
    expect(draft.strength, '500 mg');
    expect(draft.form, 'Tablet');
    expect(draft.quantity, '15');
    expect(draft.expiry, DateTime(2029, 2, 28));
  });

  test('US08 leaves unclear fields empty and never uses a manufacture date',
      () {
    final draft = parser.parse('MFG: 02/2026\nBatch: 1234\nEXP: unreadable');
    expect(draft.name, isEmpty);
    expect(draft.strength, isEmpty);
    expect(draft.form, isEmpty);
    expect(draft.quantity, isEmpty);
    expect(draft.expiry, isNull);
  });

  test('US08 leaves conflicting strengths and forms empty', () {
    final draft = parser.parse('500 mg + 125 mg\nTablet or Capsule');
    expect(draft.strength, isEmpty);
    expect(draft.form, isEmpty);
  });
}
