import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/managed_profile.dart';
import '../domain/repositories/profile_repository.dart';
import 'family_paths.dart';

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this.paths);
  final FamilyPaths paths;

  @override
  Stream<List<ManagedProfile>> watch(String familyId) =>
      paths.profiles(familyId).snapshots().map((snapshot) => [
        for (final doc in snapshot.docs)
          ManagedProfile.fromMap(doc.id, familyId, doc.data()),
      ]);

  @override
  Future<ManagedProfile> create({
    required String familyId,
    required String name,
    required String relationship,
    String avatar = 'initials',
  }) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    final ref = paths.profiles(familyId).doc();
    final profile = ManagedProfile(
      id: ref.id,
      familyId: familyId,
      name: name.trim(),
      relationship: relationship.trim(),
      avatar: avatar,
    );
    await ref.set(profile.toMap());
    return profile;
  }
}
