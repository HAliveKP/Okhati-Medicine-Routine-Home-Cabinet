import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import './app.dart';
import './core/di/providers.dart';
import './core/utils/clock.dart';
import './firebase_options.dart';
import './features/auth/data/firebase_authentication_repository.dart';
import './features/auth/presentation/viewmodels/auth_view_model.dart';
import './features/history/data/firebase_history_summary_repository.dart';
import './features/history/presentation/history_provider.dart' as dose_history;
import './features/history/presentation/viewmodels/history_view_model.dart';
import './features/reminders/data/medicine_reminder_notification_service.dart';
import './features/reminders/presentation/medicine_reminder_sync_controller.dart';
import './core/l10n/app_localizations_en.dart';
import './core/l10n/app_localizations_ne.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWith(
          (ref) => FirebaseAuthenticationRepository(),
        ),
        historySummaryRepositoryProvider.overrideWith(
          (ref) => FirebaseHistorySummaryRepository(
            doseHistoryRepository:
                ref.watch(dose_history.historyRepositoryProvider),
            medicineRepository: ref.watch(medicineRepositoryProvider),
          ),
        ),
        medicineReminderSyncControllerProvider.overrideWith((ref) {
          final MedicineReminderSyncController controller =
              MedicineReminderSyncController(
            medicines: ref.watch(medicineRepositoryProvider),
            auth: FirebaseAuth.instance,
            notifications: MedicineReminderNotificationService(),
            now: () => const RealClock().now(),
            notificationTitle: () =>
                ref.read(localeProvider).languageCode == 'ne'
                    ? AppLocalizationsNe().alarmTitle
                    : AppLocalizationsEn().alarmTitle,
          );
          unawaited(controller.start());
          ref.onDispose(() => unawaited(controller.dispose()));
          return controller;
        }),
      ],
      child: const OkhatiApp(),
    ),
  );
}
