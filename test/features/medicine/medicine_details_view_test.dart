import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/reminders/data/fake_notification_scheduler.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/presentation/views/medicine_details_view.dart';

void main() {
  late FakeClock clock;
  late MockMedicineRepository repository;

  setUp(() {
    clock = FakeClock(DateTime(2026, 11, 22, 10));
    repository = MockMedicineRepository.withSeed(clock, seedMedicines);
  });

  Widget harness({
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) {
    return ProviderScope(
      overrides: <Override>[
        medicineRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(clock),
        notificationSchedulerProvider
            .overrideWithValue(FakeNotificationScheduler()),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const Scaffold(
          body: MedicineDetailsView(medicineId: 'm2'),
        ),
      ),
    );
  }

  testWidgets('Details shows summary, stats, dose and shortcuts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.text('Amoxicillin 500 mg'), findsOneWidget);
    expect(find.text('Capsule · Tag: Cold'), findsOneWidget);
    expect(find.text('Low stock'), findsOneWidget);
    expect(find.text('Left'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('Expires'), findsOneWidget);
    expect(find.text('Jan 2027'), findsOneWidget);
    expect(find.text('Alert at'), findsOneWidget);
    expect(find.text('1 capsule, 3 times a day'), findsOneWidget);
    expect(find.text('Condition tag'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.textContaining('08:00'), findsOneWidget);
    expect(find.text('19 taken · 1 missed'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mark dose as taken'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Mark dose as taken'), findsOneWidget);
  });

  testWidgets('Mark taken decreases the quantity and shows a snackbar', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    final action = find.text('Mark dose as taken');
    await tester.scrollUntilVisible(
      action,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();

    expect((await repository.getMedicine('m2'))?.quantity, 5);
    expect(find.text('Dose marked as taken'), findsOneWidget);
  });

  testWidgets('Details shows the attached medicine photo', (tester) async {
    const String imageUrl = 'https://example.test/medicine.jpg';
    final original = (await repository.getMedicine('m2'))!;
    await repository.updateMedicine(original.copyWith(imageUrl: imageUrl));

    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is NetworkImage &&
            (widget.image as NetworkImage).url == imageUrl,
      ),
      findsOneWidget,
    );
  });

  testWidgets('Details survives Nepali at 150% text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      harness(locale: const Locale('ne'), textScale: 1.5),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('बाँकी'), findsOneWidget);
    expect(find.text('म्याद सकिने'), findsOneWidget);
  });
}
