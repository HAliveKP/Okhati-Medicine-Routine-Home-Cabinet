# Design review

The current references are the PNG files directly under `docs/design`.

## Changes

- Splash, onboarding, and sign-in use the blue gradient and rounded controls shown in the references.
- Permissions now presents the explanation and permission cards without the previous illustration panel.
- Cabinet puts search and add in the header. Search reveals the text field and condition filters.
- Today puts due doses before the other scheduled doses.
- Family uses a group summary and rounded profile cards.
- More links directly to History, MediGuide, notification settings, Settings, and Privacy and data.
- Settings uses a language selector, text-size slider, display controls, and account actions.
- Medicine entry keeps additional fields under an expandable section.

## Verification

Phone-sized widget tests cover Today, Cabinet, More, and Settings. Existing tests cover navigation, medicine entry, dose actions, permissions, and family flows. The golden test images use Flutter's test fonts and are intended for layout regression checks.

The web server can be started with `flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8767`. Firebase configuration is needed for live account data. Camera, notification, and alarm behavior also need device testing.

## Remaining visual checks

Compare the running app on a phone with the reference PNGs, including scan, scheduling, family invitation, history, and notification screens. The automated tests do not establish pixel-level equivalence with every reference.
