import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart' show authUserProvider;
import '../domain/models/managed_profile.dart';

/// Null selects the signed-in user's own cabinet.
final activeProfileProvider = StateProvider<ManagedProfile?>((ref) {
  ref.watch(authUserProvider.select((user) => user.valueOrNull?.uid));
  return null;
});

final activeProfileIdProvider = Provider<String>((ref) {
  final profile = ref.watch(activeProfileProvider);
  final uid = ref.watch(authUserProvider).valueOrNull?.uid;
  return profile?.id ?? uid ?? 'default_profile';
});
