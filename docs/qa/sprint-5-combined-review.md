# Sprint 5 combined branch review

Reviewed branch inputs: Harikrishna-Pokhrel, Anim-Shrestha, Bipul-Maharjan, and Grishma-Pokharel. The original Sprint 5 plan lists US18 and US26. Incoming work also contributes US06 notification Taken, US14 snooze, US17 Undo, US27 configurable stock thresholds, US28 restock, and US55 alarm-style reminders.

## Automated verification run

- `flutter test --no-pub test/features/today test/features/reminders test/features/medicine test/features/history test/core/alarm_sound_preference_test.dart` — passed, 69 tests.
- Focused static analysis on the six principal changed data/model/view-model files — 0 errors or warnings; 13 info-level lint suggestions.
- Full `flutter analyze --no-pub` did not finish within the available run window.
- `flutter gen-l10n` — passed from the merged ARB sources.\n- `flutter build apk --debug --no-pub` — started Gradle assemble twice but produced no completion output; build status is unverified.

## Acceptance status

| Story / delivery | Status | Evidence and remaining work |
| --- | --- | --- |
| US18 actual-time dose logging | Implemented; automated tests pass | Date and time dialog returns custom timestamp; scheduled and actual values persist separately and History renders actual time. Firestore runtime verification remains open. |
| US26 automatic stock deduction | Implemented; automated tests pass | Firestore transaction guards duplicates and insufficient stock; quantity/status and audit event update together. Firestore runtime verification remains open. |
| US06 notification Taken | Implemented in shared dose action transaction | Requires Firebase notification action/device verification. |
| US14 snooze | Implemented and covered by repository/UI paths | Device notification rescheduling remains to be exercised on Android. |
| US17 Undo | Implemented with single-use restore and audit record | Automated in-memory rollback tests pass; Firestore emulator/device validation remains open. |
| US27 threshold / US28 restock | Implemented in details UI and repositories | Threshold updates status; restock records before/after activity. Manual restock details UI lacks localized strings and needs product review. |
| US55 alarm reminders | Reminder scheduler and sound preference code are present | No Android device/emulator playback/permission verification in this run. |
| Scrum burndown and review | Incomplete | Team has not provided sprint dates, capacity, points, daily burndown values, or review acceptance. Template is retained with explicit open fields. |
| Toolchain consistency | Implemented | Local Flutter 3.50.1 / Dart 3.14.0 match `.flutter-version`; direct package versions are pinned. |

No live Firebase project or Android device was used for this review. A team review is needed to accept behaviors that depend on Firestore rules, notification permissions, alarm channels, and device OEM settings.
