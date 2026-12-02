import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/repositories/history_repository.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';
import 'package:okhati/features/reminder/presentation/widgets/taken_button_widget.dart';
import 'package:okhati/l10n/app_localizations.dart';

class _FakeHistoryRepository implements HistoryRepository {
  _FakeHistoryRepository({this.existingDose});

  final DoseLog? existingDose;
  int markCalls = 0;
  bool failNextMark = false;
  Completer<void>? pendingMark;

  @override
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    return [];
  }

  @override
  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) {
    return Stream.value(existingDose);
  }

  @override
  Future<void> markDoseAsTaken({
    required String profileId,
    required String doseId,
    required String medicineId,
    required String medicineName,
    required DateTime scheduledAt,
  }) {
    markCalls++;
    final pending = pendingMark;
    if (pending != null) return pending.future;
    if (failNextMark) {
      failNextMark = false;
      return Future.error(StateError('Write failed'));
    }
    return Future.value();
  }
}

Future<void> _pumpTakenButton(
  WidgetTester tester,
  HistoryRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        historyRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: TakenButtonWidget(
              doseId: 'dose-1',
              medicineId: 'medicine-1',
              medicineName: 'Medicine',
              profileId: 'profile-1',
              scheduledAt: DateTime(2026, 12, 2, 8),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('marks a due dose taken and ignores repeated taps', (tester) async {
    final repository = _FakeHistoryRepository()
      ..pendingMark = Completer<void>();

    await _pumpTakenButton(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('TAKEN'), findsOneWidget);

    await tester.tap(find.text('TAKEN'));
    await tester.pump();
    await tester.tap(find.text('TAKEN'));
    expect(repository.markCalls, 1);

    repository.pendingMark!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Taken'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('allows retry after a failed write', (tester) async {
    final repository = _FakeHistoryRepository()..failNextMark = true;

    await _pumpTakenButton(tester, repository);
    await tester.pumpAndSettle();

    await tester.tap(find.text('TAKEN'));
    await tester.pumpAndSettle();
    expect(find.text('TAKEN'), findsOneWidget);
    expect(repository.markCalls, 1);

    await tester.tap(find.text('TAKEN'));
    await tester.pumpAndSettle();
    expect(find.text('Taken'), findsOneWidget);
    expect(repository.markCalls, 2);
  });

  testWidgets('shows persisted taken status when reopened', (tester) async {
    final repository = _FakeHistoryRepository(
      existingDose: DoseLog(
        id: 'log-1',
        profileId: 'profile-1',
        medicineId: 'medicine-1',
        medicineName: 'Medicine',
        doseId: 'dose-1',
        scheduledAt: DateTime(2026, 12, 2, 8),
        status: DoseStatus.taken,
      ),
    );

    await _pumpTakenButton(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text('Taken'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(repository.markCalls, 0);
  });
}
