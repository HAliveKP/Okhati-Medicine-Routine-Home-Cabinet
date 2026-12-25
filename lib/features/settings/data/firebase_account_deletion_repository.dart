import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/repositories/account_deletion_repository.dart';

class FirebaseAccountDeletionRepository implements AccountDeletionRepository {
  FirebaseAccountDeletionRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    GoogleSignIn? google,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _google = google ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final GoogleSignIn _google;

  @override
  bool get requiresPasswordReauthentication =>
      _auth.currentUser?.providerData
          .any((provider) => provider.providerId == 'password') ??
      false;

  @override
  Future<void> deleteAccount({String? password}) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const AccountDeletionException(AccountDeletionFailure.signedOut);
    }

    final DocumentReference<Map<String, dynamic>> userRef =
        _firestore.collection('users').doc(user.uid);
    try {
      await _ensureFamilyOwnershipTransferred(userRef, user.uid);
      await _reauthenticate(user, password);
      await _deleteStorageTree(_storage.ref().child('users/${user.uid}'));
      await _deleteUserCollections(userRef);
      await userRef.delete();
      await user.delete();
      await _auth.signOut();
    } on AccountDeletionException {
      rethrow;
    } catch (_) {
      throw const AccountDeletionException(AccountDeletionFailure.failed);
    }
  }

  Future<void> _ensureFamilyOwnershipTransferred(
    DocumentReference<Map<String, dynamic>> userRef,
    String uid,
  ) async {
    final Map<String, dynamic> data =
        (await userRef.get()).data() ?? const <String, dynamic>{};
    final Object? ownedIds = data['ownedFamilyIds'];
    final bool hasOwnedIds = ownedIds is List && ownedIds.isNotEmpty;
    final bool hasOwnedId = _hasValue(data['ownedFamilyId']);
    final bool hasOwnerFlag = data['familyOwner'] == true ||
        data['isFamilyOwner'] == true ||
        data['familyRole'] == 'owner';
    final Object? ownerId =
        data['familyOwnerUid'] ?? data['familyOwnerId'] ?? data['ownerUid'];
    final bool ownsReferencedGroup =
        _hasValue(data['familyId'] ?? data['familyGroupId']) && ownerId == uid;

    if (hasOwnedIds || hasOwnedId || hasOwnerFlag || ownsReferencedGroup) {
      throw const AccountDeletionException(
        AccountDeletionFailure.transferFamilyOwnership,
      );
    }

    // The current family feature is local-only. These account-scoped markers
    // allow a future persisted family service to block deletion safely.
    for (final String collectionName in <String>[
      'ownedFamilies',
      'familyOwnership',
    ]) {
      final QuerySnapshot<Map<String, dynamic>> ownedRecords =
          await userRef.collection(collectionName).limit(1).get();
      if (ownedRecords.docs.isNotEmpty) {
        throw const AccountDeletionException(
          AccountDeletionFailure.transferFamilyOwnership,
        );
      }
    }
  }

  bool _hasValue(Object? value) =>
      value is String ? value.trim().isNotEmpty : value != null;

  Future<void> _reauthenticate(User user, String? password) async {
    try {
      if (user.providerData
          .any((provider) => provider.providerId == 'password')) {
        final String? email = user.email;
        if (email == null || password == null || password.isEmpty) {
          throw const AccountDeletionException(
            AccountDeletionFailure.reauthenticationRequired,
          );
        }
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: password),
        );
        return;
      }

      if (user.providerData
          .any((provider) => provider.providerId == 'google.com')) {
        final GoogleSignInAccount? account = await _google.signIn();
        if (account == null) {
          throw const AccountDeletionException(
            AccountDeletionFailure.reauthenticationRequired,
          );
        }
        final GoogleSignInAuthentication tokens =
            await account.authentication;
        await user.reauthenticateWithCredential(
          GoogleAuthProvider.credential(
            idToken: tokens.idToken,
            accessToken: tokens.accessToken,
          ),
        );
        return;
      }

      throw const AccountDeletionException(
        AccountDeletionFailure.reauthenticationRequired,
      );
    } on AccountDeletionException {
      rethrow;
    } on FirebaseAuthException {
      throw const AccountDeletionException(
        AccountDeletionFailure.reauthenticationRequired,
      );
    } catch (_) {
      throw const AccountDeletionException(
        AccountDeletionFailure.reauthenticationRequired,
      );
    }
  }

  Future<void> _deleteUserCollections(
    DocumentReference<Map<String, dynamic>> userRef,
  ) async {
    for (final String collectionName in <String>[
      'medicines',
      'doseLogs',
      'schedules',
      'reminders',
      'profiles',
      'settings',
      'notifications',
      'familyMemberships',
      'ownedFamilies',
      'familyOwnership',
    ]) {
      await _deleteCollection(userRef.collection(collectionName));
    }
  }

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final QuerySnapshot<Map<String, dynamic>> page =
          await collection.limit(400).get();
      if (page.docs.isEmpty) return;
      final WriteBatch batch = _firestore.batch();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> document
          in page.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
  }

  Future<void> _deleteStorageTree(Reference reference) async {
    final ListResult contents = await reference.listAll();
    for (final Reference item in contents.items) {
      await item.delete();
    }
    for (final Reference prefix in contents.prefixes) {
      await _deleteStorageTree(prefix);
    }
  }
}
