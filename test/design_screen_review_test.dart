import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/core/theme/app_theme.dart';
import 'package:okhati/core/widgets/app_bottom_nav.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/repositories/dose_history_repository.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';
import 'package:okhati/features/medicine/data/mock_medicine_repository.dart';
import 'package:okhati/features/medicine/presentation/views/cabinet_view.dart';
import 'package:okhati/features/reminders/data/fake_notification_scheduler.dart';
import 'package:okhati/features/settings/presentation/views/more_view.dart';
import 'package:okhati/features/settings/presentation/views/settings_view.dart';
import 'package:okhati/features/today/data/mock_today_repository.dart';
import 'package:okhati/features/today/presentation/views/today_view.dart';

class _ReviewHistory implements DoseHistoryRepository {
  @override
  Stream<DoseLog?> watchDoseLog(String profileId, String doseId) =>
      Stream.value(null);
  @override
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  ) async =>
      [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final clock = FakeClock(DateTime(2026, 11, 22, 14));
  for (final entry in <String, Widget>{
    'today': const TodayView(),
    'cabinet': const CabinetView(),
    'more': const MoreView(),
    'settings': const SettingsView(),
  }.entries) {
    testWidgets('design review ${entry.key} renders at phone size',
        (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: '/review',
        routes: [
          GoRoute(
            path: '/review',
            builder: (_, __) => Scaffold(
              body: entry.value,
              bottomNavigationBar: entry.key == 'settings'
                  ? null
                  : AppBottomNav(
                      currentIndex: switch (entry.key) {
                        'today' => 0,
                        'cabinet' => 1,
                        _ => 3
                      },
                      onTabTapped: (_) {},
                    ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(clock),
            authUserProvider.overrideWith((ref) => Stream.value(null)),
            profileNameProvider.overrideWithValue('Sita'),
            activeProfileIdProvider.overrideWithValue('review'),
            medicineRepositoryProvider.overrideWithValue(
              MockMedicineRepository.withSeed(clock, seedMedicines),
            ),
            todayRepositoryProvider
                .overrideWithValue(MockTodayRepository(clock)),
            historyRepositoryProvider.overrideWithValue(_ReviewHistory()),
            notificationSchedulerProvider
                .overrideWithValue(FakeNotificationScheduler()),
          ],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            theme: AppTheme.light,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/${Platform.isLinux ? 'linux/' : ''}design_${entry.key}.png',
        ),
      );
      if (entry.key == 'settings') {
        await tester.tap(find.text('नेपाली'));
        await tester.pumpAndSettle();
        expect(find.text('नेपाली'), findsWidgets);
      }
    });
  }
}
