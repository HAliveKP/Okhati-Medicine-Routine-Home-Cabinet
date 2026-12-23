# Sprint 5 plan

## Goal

Make dose history reflect when a dose was actually taken and keep medicine stock
consistent with each Taken action.

## Stories and acceptance checks

| Story | Scope | Acceptance checks |
| --- | --- | --- |
| US18 – Actual-time dose logging | Date/time selection for a Taken action; scheduled and actual timestamps in dose history | Implemented; unit, Today widget and History coverage pass. Firebase transaction runtime still needs emulator/project review. |
| US26 – Automatic stock deduction | Decrement the prescribed dose amount in the same Firestore transaction as the log | Implemented; mock regression verifies amount, duplicate guard and insufficient stock. Firebase transaction runtime still needs emulator/project review. |
| Scrum – Delivery | Shared SDK/dependency pins and Sprint 5 review | Flutter 3.50.1 / Dart 3.14.0 and exact direct package pins are committed. Team review and burndown inputs remain open. |

## Sprint burndown

Track remaining story points at each daily check-in. The team has not supplied
sprint dates, capacity, or story point estimates, so the burndown remains an
unpopulated template rather than a claimed velocity report.

| Check-in | Planned remaining | Actual remaining | Notes |
| --- | ---: | ---: | --- |
| Sprint start | — | — | Open: team to confirm dates, capacity, and story points |
| Day 1 | — | — | Open: record at daily check-in |
| Day 2 | — | — | Open: record at daily check-in |
| Day 3 | — | — | Open: record at daily check-in |
| Day 4 | — | — | Open: record at daily check-in |
| Day 5 | 0 | — | Open: sprint review and team acceptance |

## Review coordination

At sprint review, demonstrate a dose logged at a custom time, confirm its
scheduled time remains unchanged in History, show the live cabinet quantity,
retry the same dose to confirm no second deduction, and attempt a dose larger
than available stock. Record accepted, deferred, and follow-up work here.

## Team progress

| Work item | Owner | Status | Review evidence |
| --- | --- | --- | --- |
| US18 | App team | Implemented; automated tests pass; Firebase runtime review open | `actualAt` / `scheduledAt` persistence and History display |
| US26 | App team | Implemented; automated tests pass; Firebase runtime review open | Firestore transaction, quantity/status update, duplicate and stock guards |
| Toolchain pins | Scrum master | Implemented and checked locally | `.flutter-version`, exact pubspec constraints, `pubspec.lock`, CI version file |
| Team burndown/review | Scrum master + team | Open | Add sprint dates, estimates, daily remaining points, and acceptance record |
