import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/settings/presentation/display_preferences.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/reminder_suggestion.dart';

void main() {
  test('reminder review requires repeated late logs for the same medicine', () {
    final scheduled = DateTime(2026, 12, 20, 8);
    DoseLog log(int delay, {DoseStatus status = DoseStatus.taken}) => DoseLog(
          id: '$delay',
          profileId: 'person',
          medicineId: 'medicine',
          medicineName: 'Medicine',
          scheduledAt: scheduled,
          status: status,
          takenAt: scheduled.add(Duration(minutes: delay)),
        );
    expect(suggestReminderReview([log(40), log(45)]), isNull);
    expect(
      suggestReminderReview([log(10), log(20), log(40), log(60), log(80)]),
      isNull,
    );
    expect(
      suggestReminderReview([log(40), log(42), log(45), log(48), log(50)])
          ?.minutesLater,
      45,
    );
    expect(
      suggestReminderReview([
        log(40, status: DoseStatus.missed),
        log(42),
        log(45),
        log(48),
        log(50),
      ]),
      isNull,
    );
  });

  test('Bikram Sambat conversion matches known new year', () {
    expect(
      bikramSambatDate(DateTime(2024, 4, 13), nepali: true),
      contains('२०८१'),
    );
    expect(
      bikramSambatDate(DateTime(2024, 4, 13), nepali: false),
      contains('2081'),
    );
  });
}
