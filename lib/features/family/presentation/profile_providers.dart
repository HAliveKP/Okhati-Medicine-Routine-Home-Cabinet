import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/family_paths.dart';
import '../data/firebase_profile_repository.dart';
import '../domain/models/family_member.dart';
import '../domain/models/managed_profile.dart';
import '../domain/repositories/profile_repository.dart';
import 'family_group_provider.dart';

class FamilyContext {
  const FamilyContext(this.id, this.role, {this.name = ''});
  final String id;
  final FamilyRole role;
  final String name;
  bool get canManage => role == FamilyRole.owner || role == FamilyRole.editor;
}

final familyContextProvider = StreamProvider<FamilyContext?>((ref) {
  ref.watch(authUserProvider);
  return ref.watch(familyGroupRepositoryProvider).watchMyGroup().map(
        (group) => group == null
            ? null
            : FamilyContext(group.id, group.myRole, name: group.name),
      );
});

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FirebaseProfileRepository(FamilyPaths(FirebaseFirestore.instance)),
);

final managedProfilesProvider = StreamProvider<List<ManagedProfile>>((ref) {
  final family = ref.watch(familyContextProvider).valueOrNull;
  if (family == null) return Stream.value(const []);
  return ref.watch(profileRepositoryProvider).watch(family.id);
});
