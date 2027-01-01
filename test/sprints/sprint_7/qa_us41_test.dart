import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/core/widgets/async_state_view.dart';
import 'package:okhati/features/family/domain/models/managed_profile.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart'
    show DoseLog;
import 'package:okhati/features/history/domain/repositories/dose_history_repository.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';
import 'package:okhati/features/reminders/data/fake_notification_scheduler.dart';
import 'package:okhati/features/family/presentation/active_profile_provider.dart';
import 'package:okhati/features/family/presentation/profile_providers.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/today/domain/models/dose.dart';
import 'package:okhati/features/today/domain/repositories/today_repository.dart';
import 'package:okhati/features/today/presentation/views/today_view.dart';
import 'package:okhati/features/today/presentation/widgets/dose_tile.dart';

const _parent = ManagedProfile(
  id: 'parent',
  familyId: 'family',
  name: 'Parent',
  relationship: 'Mother',
);

// Isolates the Today widget from Firebase in this simulated QA harness.
class _HistoryStub implements DoseHistoryRepository {
  @override
  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) =>
      Stream.value(null);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RoutineSource implements TodayRepository, LiveTodayRepository {
  final doses = <Dose>[];
  final updates = StreamController<List<Dose>>.broadcast();
  bool offline = false;
  bool cached = false;
  bool error = false;

  @override
  Future<List<Dose>> listDoses() async {
    if (error) throw StateError('Read failed');
    if (offline && !cached) throw const SocketException('Offline');
    return List.of(doses);
  }

  void remoteStatus(DoseStatus status) {
    doses[0] = doses[0].copyWith(status: status);
    updates.add(List.of(doses));
  }

  @override
  Stream<List<Dose>> watchDoses() => updates.stream;

  @override
  Future<bool> markTaken(String doseId, {DateTime? takenAt}) async => false;
  @override
  Future<bool> undoTaken(String doseId) async => false;
  @override
  Future<void> snooze(String doseId, Duration by) async {}
}

void main() {
  final clock = FakeClock(DateTime(2026, 11, 22, 10));
  Dose dose() => Dose(
        id: 'd1',
        medicineId: 'm1',
        medicineName: 'Test medicine',
        strength: '10 mg',
        doseLabel: '1 tablet',
        scheduledAt: clock.now(),
        status: DoseStatus.due,
      );

  Widget harness(_RoutineSource source) => ProviderScope(
        overrides: [
          authUserProvider.overrideWith((ref) => Stream.value(null)),
          activeProfileProvider.overrideWith((ref) => _parent),
          managedProfilesProvider
              .overrideWith((ref) => Stream.value([_parent])),
          profileNameProvider.overrideWith((ref) => 'Me'),
          clockProvider.overrideWithValue(clock),
          todayRepositoryProvider.overrideWithValue(source),
          medicineRepositoryProvider
              .overrideWithValue(MockMedicineRepository(clock)),
          missedDoseServiceProvider.overrideWithValue(null),
          historyRepositoryProvider.overrideWithValue(_HistoryStub()),
          notificationSchedulerProvider
              .overrideWithValue(FakeNotificationScheduler()),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: TodayView()),
        ),
      );

  for (final status in [DoseStatus.taken, DoseStatus.missed]) {
    testWidgets(
        'dependent routine reflects remote ${status.name} within 3 seconds',
        (tester) async {
      final source = _RoutineSource()..doses.add(dose());
      await tester.pumpWidget(harness(source));
      await tester.pumpAndSettle();
      source.remoteStatus(status);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      final expected = status == DoseStatus.taken
          ? DoseTileStatus.taken
          : DoseTileStatus.missed;
      expect(tester.widget<DoseTile>(find.byType(DoseTile)).status, expected);
    });
  }

  testWidgets('dependent routine shows empty state', (tester) async {
    await tester.pumpWidget(harness(_RoutineSource()));
    await tester.pumpAndSettle();
    expect(find.byType(DoseTile), findsNothing);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('dependent routine shows read error', (tester) async {
    await tester.pumpWidget(harness(_RoutineSource()..error = true));
    await tester.pumpAndSettle();
    expect(find.byType(AsyncStateView), findsOneWidget);
  });

  testWidgets('offline cached routine remains visible', (tester) async {
    final source = _RoutineSource()
      ..offline = true
      ..cached = true
      ..doses.add(dose());
    await tester.pumpWidget(harness(source));
    await tester.pumpAndSettle();
    expect(find.byType(DoseTile), findsOneWidget);
  });

  testWidgets('offline without cache shows an error', (tester) async {
    await tester.pumpWidget(harness(_RoutineSource()..offline = true));
    await tester.pumpAndSettle();
    expect(find.byType(AsyncStateView), findsOneWidget);
  });
}
