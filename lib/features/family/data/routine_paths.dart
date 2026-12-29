import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/managed_profile.dart';
import 'family_paths.dart';

/// A repository captures one profile for its lifetime.
class RoutinePaths {
  const RoutinePaths(this.firestore, this.profile);
  final FirebaseFirestore firestore;
  final ManagedProfile? profile;

  DocumentReference<Map<String, dynamic>> root(String uid) {
    final selected = profile;
    final paths = FamilyPaths(firestore);
    return selected == null
        ? paths.user(uid)
        : paths.profile(selected.familyId, selected.id);
  }

  String profileId(String uid) => profile?.id ?? uid;
}
