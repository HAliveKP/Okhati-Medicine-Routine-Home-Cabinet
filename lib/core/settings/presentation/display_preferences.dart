import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nepali_utils/nepali_utils.dart';

import '../../di/providers.dart';

final bikramSambatProvider = StateProvider<bool>((ref) {
  try {
    return ref.watch(sharedPreferencesProvider).getBool('app.bikramSambat') ??
        false;
  } on StateError {
    return false;
  }
});

final readAloudProvider = StateProvider<bool>((ref) {
  try {
    return ref.watch(sharedPreferencesProvider).getBool('app.readAloud') ??
        true;
  } on StateError {
    return true;
  }
});

Future<void> saveDisplayPreference(
  WidgetRef ref,
  String key,
  bool value,
) async {
  try {
    await ref.read(sharedPreferencesProvider).setBool(key, value);
  } on StateError {
    // Isolated widget tests may omit persistent storage.
  }
}

/// Returns null outside the calendar package's supported date range.
String? bikramSambatDate(DateTime date, {required bool nepali}) {
  try {
    return NepaliDateFormat.yMMMMd(nepali ? Language.nepali : Language.english)
        .format(date.toNepaliDateTime());
  } on RangeError {
    return null;
  } on ArgumentError {
    return null;
  }
}
