import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/medicine/domain/models/medicine_history.dart';
import 'package:okhati/features/medicine/presentation/viewmodels/medicine_history_provider.dart';
import 'package:okhati/features/medicine/presentation/widgets/medicine_history_section.dart';

void main() {
  DoseLog log(int day, DoseStatus status, {String medicine = 'm'}) => DoseLog(
        id: '$day-$status',
        profileId: 'p',
        medicineId: medicine,
        medicineName: 'Test',
        scheduledAt: DateTime(2026, 5, day),
        status: status,
      );
  final history = MedicineHistory(
    [
      log(1, DoseStatus.taken),
      log(2, DoseStatus.missed),
      log(3, DoseStatus.skipped),
      log(4, DoseStatus.snoozed),
      log(5, DoseStatus.taken, medicine: 'other'),
    ],
    'm',
  );

  test('US35 filters and sorts logs and counts only final statuses', () {
    expect(history.logs.map((e) => e.scheduledAt.day), [3, 2, 1]);
    expect(history.adherence, closeTo(100 / 3, 0.001));
    expect(
      history.onDay(DateTime(2026, 5, 2)).single.status,
      DoseStatus.missed,
    );
    expect(MedicineHistory([], 'm').adherence, 0);
  });

  testWidgets('US35 displays history and navigates the month heatmap',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(FakeClock(DateTime(2026, 5, 10))),
          medicineHistoryProvider('m').overrideWith((ref) async => history),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MedicineHistorySection(medicineId: 'm'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Adherence: 33.3%'), findsOneWidget);
    expect(find.text('Taken'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Skipped'), findsOneWidget);
    expect(find.text('May 2026'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('April 2026'), findsOneWidget);
  });
}
