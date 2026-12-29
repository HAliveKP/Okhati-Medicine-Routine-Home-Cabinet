import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/family_paths.dart';
import '../data/firebase_profile_repository.dart';
import '../domain/models/family_member.dart';
import '../domain/models/managed_profile.dart';
import '../domain/repositories/profile_repository.dart';

class FamilyContext {
  const FamilyContext(this.id, this.role);
  final String id;
  final FamilyRole role;
  bool get canManage => role == FamilyRole.owner || role == FamilyRole.editor;
}

final familyContextProvider = StreamProvider<FamilyContext?>((ref) {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  final paths = FamilyPaths(FirebaseFirestore.instance);
  return paths.user(user.uid).snapshots().map((doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final id = data['familyId'] as String? ?? user.uid;
    final role = FamilyRole.values.where((r) => r.name == data['familyRole']).firstOrNull
        ?? (id == user.uid ? FamilyRole.owner : FamilyRole.viewer);
    return FamilyContext(id, role);
  });
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) =>
    FirebaseProfileRepository(FamilyPaths(FirebaseFirestore.instance)));

final managedProfilesProvider = StreamProvider<List<ManagedProfile>>((ref) {
  final family = ref.watch(familyContextProvider).valueOrNull;
  if (family == null) return Stream.value(const []);
  return ref.watch(profileRepositoryProvider).watch(family.id);
});
