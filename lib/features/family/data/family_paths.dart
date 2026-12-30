import 'package:cloud_firestore/cloud_firestore.dart';

/// Locations shared by managed profiles and their routine data.
class FamilyPaths {
  const FamilyPaths(this.firestore);
  final FirebaseFirestore firestore;

  DocumentReference<Map<String, dynamic>> user(String uid) =>
      firestore.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> family(String id) =>
      firestore.collection('families').doc(id);

  CollectionReference<Map<String, dynamic>> profiles(String familyId) =>
      family(familyId).collection('profiles');

  DocumentReference<Map<String, dynamic>> profile(String familyId, String id) =>
      profiles(familyId).doc(id);
}
