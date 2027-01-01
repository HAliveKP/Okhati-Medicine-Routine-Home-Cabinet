import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/dashboard/domain/today_dose.dart';
import 'package:okhati/features/dashboard/presentation/today_dashboard.dart';

final _todayProviderKey = Object();

void main() {
  testWidgets('shows morning noon night and dose status', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey(_todayProviderKey),
        overrides: [
          todayDosesProvider.overrideWith(
            (ref) async => [
              TodayDose(
                medicineName: 'Vitamin D',
                strength: '1000 IU',
                time: DateTime(2026, 11, 26, 8),
                period: DosePeriod.morning,
                status: DoseStatus.pending,
              ),
              TodayDose(
                medicineName: 'Calcium',
                strength: '500 mg',
                time: DateTime(2026, 11, 26, 13),
                period: DosePeriod.noon,
                status: DoseStatus.taken,
              ),
              TodayDose(
                medicineName: 'Iron',
                strength: '18 mg',
                time: DateTime(2026, 11, 26, 20),
                period: DosePeriod.night,
                status: DoseStatus.pending,
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: TodayDashboard()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Noon'), findsOneWidget);
    expect(find.text('Night'), findsOneWidget);
    expect(find.text('Vitamin D'), findsOneWidget);
    expect(find.text('Calcium'), findsOneWidget);
    expect(find.text('Iron'), findsOneWidget);
    expect(find.text('Taken'), findsOneWidget);
  });

  testWidgets('shows empty and error states', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey(_todayProviderKey),
        overrides: [
          todayDosesProvider.overrideWith((ref) async => <TodayDose>[]),
        ],
        child: const MaterialApp(home: TodayDashboard()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No medicines scheduled for today.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayDosesProvider
              .overrideWith((ref) async => throw Exception('offline')),
        ],
        child: const MaterialApp(home: TodayDashboard()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load today’s medicines.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('shows dashboard in Nepali', (tester) async {
    final container = ProviderContainer(
      overrides: [
        todayDosesProvider.overrideWith((ref) async => <TodayDose>[]),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(todayDosesProvider.future), isEmpty);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('ne'),
          supportedLocales: [Locale('en'), Locale('ne')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: TodayDashboard(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('आजका लागि औषधि तालिका छैन।'), findsOneWidget);
  });
}
