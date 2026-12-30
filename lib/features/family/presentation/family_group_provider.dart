import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/firebase_family_group_repository.dart';
import '../domain/models/family_group.dart';
import '../domain/repositories/family_group_repository.dart';

final familyGroupRepositoryProvider = Provider<FamilyGroupRepository>((ref) {
  ref.watch(authUserProvider);
  return FirebaseFamilyGroupRepository();
});

final myFamilyGroupProvider = StreamProvider.autoDispose<FamilyGroup?>((ref) {
  return ref.watch(familyGroupRepositoryProvider).watchMyGroup();
});
