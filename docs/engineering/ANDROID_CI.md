# Android CI

The [Android CI workflow](../../.github/workflows/android-ci.yml) runs on pull requests and can be started manually. It installs the Flutter version in `.flutter-version`, Java 17 and the Android SDK, then resolves dependencies, generates localizations, analyzes the project, runs the existing Flutter tests and builds a debug APK. A failed step stops the job.

## Run and inspect

Open the repository's **Actions** tab, select **Android CI**, choose **Run workflow**, and select the branch. Pull requests run automatically. Manual runs require the workflow to exist on the default branch.

Open a run and select the **android-debug** job to inspect step logs. After a successful build, download **okhati-debug-apk** from the run's **Artifacts** section. Extract the archive to obtain `app-debug.apk`.

## Local equivalent

Use the Flutter version in `.flutter-version`, Java 17 and the Android SDK configured for Flutter. From the repository root, run

```sh
flutter pub get
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
flutter build apk --debug --no-pub
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`. This workflow validates debug builds only and does not publish releases. The Android project initializes Firebase from the Dart configuration; no configuration injection is performed by CI.
