import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/models/family_member.dart';
import '../domain/repositories/invite_repository.dart';

class FirebaseInviteRepository implements InviteRepository {
  FirebaseInviteRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  @override
  Future<FamilyInvite> createInvite(FamilyRole role) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const InviteRepositoryException('unauthenticated');
    try {
      final DocumentSnapshot<Map<String, dynamic>> profile =
          await _firestore.collection('users').doc(user.uid).get();
      final Object? rawFamilyId = profile.data()?['familyId'];
      final HttpsCallableResult<dynamic> result =
          await _functions.httpsCallable('createInvite').call(<String, Object?>{
        if (rawFamilyId is String && rawFamilyId.isNotEmpty)
          'familyId': rawFamilyId,
        'role': role.name,
      });
      final Map<String, dynamic> data =
          Map<String, dynamic>.from(result.data as Map);
      final Object? rawExpiry = data['expiresAt'];
      if (data['code'] is! String ||
          data['familyId'] is! String ||
          rawExpiry is! num) {
        throw const InviteRepositoryException('invalid-response');
      }
      return FamilyInvite(
        code: data['code'] as String,
        familyId: data['familyId'] as String,
        role: role,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(rawExpiry.toInt()),
      );
    } on FirebaseFunctionsException catch (error) {
      throw InviteRepositoryException(error.code);
    }
  }

  @override
  Future<void> redeemInvite(String code) async {
    if (_auth.currentUser == null) {
      throw const InviteRepositoryException('unauthenticated');
    }
    try {
      await _functions.httpsCallable('redeemInvite').call(<String, Object?>{
        'code': code.trim(),
      });
    } on FirebaseFunctionsException catch (error) {
      throw InviteRepositoryException(error.code);
    }
  }
}
