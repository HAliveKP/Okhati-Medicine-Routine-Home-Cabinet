# Sprint 5 plan

## Goal

Make dose history reflect when a dose was actually taken and keep medicine stock
consistent with each Taken action.

## Stories and acceptance checks

| Story | Scope | Acceptance checks |
| --- | --- | --- |
| US18 – Actual-time dose logging | Date/time selection for a Taken action; scheduled and actual timestamps in dose history | Both times persist independently; actual time is visible in History; repeated action does not create another log |
| US26 – Automatic stock deduction | Decrement the prescribed dose amount in the same Firestore transaction as the log | Stock and log commit together; duplicate actions do not decrement twice; insufficient stock leaves both unchanged; medicine status updates with quantity |
| Scrum – Delivery | Shared SDK/dependency pins and Sprint 5 review | All contributors use Flutter 3.50.1 / Dart 3.14.0 and the committed lockfile; review stories against acceptance checks |

## Sprint burndown

Track remaining story points at each daily check-in. The sprint team should set
the point estimates and sprint dates at planning; until then the baseline is
shown as pending rather than inventing capacity.

| Check-in | Planned remaining | Actual remaining | Notes |
| --- | ---: | ---: | --- |
| Sprint start | TBD | TBD | Confirm dates, capacity, and story points |
| Day 1 | TBD | TBD | |
| Day 2 | TBD | TBD | |
| Day 3 | TBD | TBD | |
| Day 4 | TBD | TBD | |
| Day 5 | 0 | TBD | Sprint review and acceptance |

## Review coordination

At sprint review, demonstrate a dose logged at a custom time, confirm its
scheduled time remains unchanged in History, show the live cabinet quantity,
retry the same dose to confirm no second deduction, and attempt a dose larger
than available stock. Record accepted, deferred, and follow-up work here.

## Team progress

| Work item | Owner | Status | Review evidence |
| --- | --- | --- | --- |
| US18 | App team | Implemented; pending team review | `actualAt` / `scheduledAt` persistence and History display |
| US26 | App team | Implemented; pending team review | Firestore transaction, quantity/status update, duplicate and stock guards |
| Toolchain pins | Scrum master | Implemented | `.flutter-version`, exact pubspec constraints, `pubspec.lock`, CI version file |
