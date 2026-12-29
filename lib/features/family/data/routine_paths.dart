import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/managed_profile.dart';

/// A repository captures one profile for its lifetime.
class RoutinePaths {
  const RoutinePaths(this.firestore, this.profile);
  final FirebaseFirestore firestore;
  final ManagedProfile? profile;

  DocumentReference<Map<String, dynamic>> root(String uid) {
    return firestore.doc(pathFor(uid, profile));
  }

  static String pathFor(String uid, ManagedProfile? profile) => profile == null
      ? 'users/$uid'
      : 'families/${profile.familyId}/profiles/${profile.id}';

  String profileId(String uid) => profile?.id ?? uid;
}
