import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/today/domain/models/dose.dart';
import 'package:okhati/features/today/domain/repositories/today_repository.dart';
import 'package:okhati/features/today/presentation/views/today_view.dart';
import 'package:okhati/features/today/data/mock_today_repository.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart'
    show MockMedicineRepository, seedMedicines;
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/repositories/dose_history_repository.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';
import 'package:okhati/features/reminder/presentation/widgets/taken_button_widget.dart';
import 'package:okhati/features/reminders/data/fake_notification_scheduler.dart';

void main() {
  final FakeClock clock = FakeClock(DateTime(2026, 11, 22, 10));

  Widget harness({
    Locale locale = const Locale('en'),
    double textScale = 1.0,
    List<Override> overrides = const <Override>[],
    TodayRepository? todayRepository,
    MockMedicineRepository? medicineRepository,
  }) {
    return ProviderScope(
      overrides: <Override>[
        clockProvider.overrideWithValue(clock),
        todayRepositoryProvider.overrideWithValue(
          todayRepository ?? MockTodayRepository(clock),
        ),
        medicineRepositoryProvider.overrideWithValue(
          medicineRepository ??
              MockMedicineRepository.withSeed(clock, seedMedicines),
        ),
        activeProfileIdProvider.overrideWith((ref) => 'test-profile'),
        profileNameProvider.overrideWith((ref) => 'Sita'),
        notificationSchedulerProvider.overrideWithValue(
          FakeNotificationScheduler(),
        ),
        historyRepositoryProvider
            .overrideWithValue(_TestDoseHistoryRepository()),
        ...overrides,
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
        home: const Scaffold(body: TodayView()),
      ),
    );
  }

  testWidgets('Today shows doses, cabinet summary and insight', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Sita'), findsOneWidget);
    expect(find.text('Cetirizine'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.text('Vitamin D3'), findsOneWidget);
    expect(find.text('MEDICINE CABINET'), findsOneWidget);
    expect(find.text('12 medicines'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Weekly insight'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Weekly insight'), findsOneWidget);
  });

  testWidgets('Taken on the due dose removes the action row', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Snooze'), findsOneWidget);
    await tester.tap(find.byType(TakenButtonWidget));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Log actual time'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Snooze'), findsNothing);
    expect(find.text('Taken'), findsWidgets);
  });

  testWidgets('Taken action records the timestamped dose and deducts stock', (
    tester,
  ) async {
    final MockMedicineRepository medicines =
        MockMedicineRepository.withSeed(clock, seedMedicines);
    await tester.pumpWidget(
      harness(
        todayRepository: MockTodayRepository(clock),
        medicineRepository: medicines,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TakenButtonWidget));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await medicines.getMedicine('m2'))?.quantity, 5);
  });

  testWidgets('Today shows the empty state when nothing is scheduled', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        overrides: <Override>[
          todayRepositoryProvider.overrideWithValue(_EmptyTodayRepository()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nothing scheduled today'), findsOneWidget);
  });

  testWidgets('Today survives Nepali at 150% text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      harness(locale: const Locale('ne'), textScale: 1.5),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('सीता'), findsNothing);
    expect(find.text('Sita'), findsOneWidget);
    expect(find.text('आज'), findsOneWidget);
  });
}

class _EmptyTodayRepository implements TodayRepository {
  @override
  Future<List<Dose>> listDoses() async => const <Dose>[];

  @override
  Future<bool> markTaken(String doseId, {DateTime? takenAt}) async => false;

  @override
  Future<bool> undoTaken(String doseId) async => false;

  @override
  Future<void> snooze(String doseId, Duration by) async {}
}

class _TestDoseHistoryRepository implements DoseHistoryRepository {
  @override
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  ) async =>
      const <DoseLog>[];

  @override
  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) =>
      Stream<DoseLog?>.value(null);

  @override
  Future<bool> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required String medicineStrength,
    required DateTime scheduledAt,
    DateTime? takenAt,
  }) async =>
      true;

  @override
  Future<void> snoozeDose({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required String medicineStrength,
    required DateTime scheduledAt,
    required DateTime snoozedUntil,
  }) async {}
}
