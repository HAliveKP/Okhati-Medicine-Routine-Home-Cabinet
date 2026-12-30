# Okhati

Okhati is an Android-first Flutter medicine routine and home cabinet app. It includes English and Nepali interfaces, reminders, medicine scanning, dose history, family sharing and MediGuide.

## Run locally

Install Flutter 3.50.1 or a compatible SDK and the Android SDK, then run

```sh
flutter pub get
flutter gen-l10n
flutter devices
flutter run -d <device-id>
```

Firebase configuration is provided in `lib/firebase_options.dart`. Use a development Firebase project for testing. For local Auth and Firestore emulators, run the emulators and pass `--dart-define=USE_FIREBASE_EMULATORS=true`. The Android emulator connects through `10.0.2.2`.

## Backend

From the repository root, install and build the functions.

```sh
npm --prefix firebase/functions ci
npm --prefix firebase/functions run build
npm --prefix firebase/functions run test:unit
```

Deploy Firestore rules and Functions to the intended Firebase project using the Firebase CLI. Configure the `GEMINI_API_KEY` secret for MediGuide and enable Firebase Cloud Messaging for Android or APNs for iOS. Configure platform OAuth clients for Google sign-in. Family sharing and push delivery require the deployed backend.

## Verification

```sh
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
flutter test integration_test -d <device-id>
```

Firebase emulator tests are available under `firebase/functions/test`. See [the user flow review](docs/qa/USER_FLOW_REVIEW.md) for verification status and remaining device checks.

## Design

The images in `docs/design` are reference screens. Runtime assets live under `assets`. Navigation is configured in `lib/core/router` and feature code lives under `lib/features`.

## Limitations

Web push is not configured. Camera scanning, speech, notifications and Google sign-in depend on platform capabilities. Shared reminder checks use the time zone saved with each medicine. Validate clinical safety, privacy and delivery on devices before production use.
