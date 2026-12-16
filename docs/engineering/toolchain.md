# Shared Flutter toolchain

Use the checked-in `.flutter-version` (Flutter **3.50.1**, stable) on every
developer machine and in CI. This SDK includes Dart **3.14.0**. The app's Dart
constraint remains in `pubspec.yaml`; `pubspec.lock` is the authoritative
resolved package set and must be committed with dependency changes. Direct
package constraints are exact versions to prevent different machines from
resolving different releases.

After selecting the matching Flutter SDK, run `flutter pub get`, then
`flutter analyze` and `flutter test`. Do not hand edit transitive versions in
`pubspec.lock`; resolve them with the pinned Flutter/Dart toolchain.

## Direct package set

The exact direct package versions are recorded in `pubspec.yaml` and
`pubspec.lock`. Flutter SDK packages (`flutter`, `flutter_localizations`, and
`flutter_test`) come from Flutter 3.50.1.
