import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/repositories/authentication_repository.dart';
import '../../reminders/data/family_messaging.dart'
    show unregisterFamilyPushToken;

class FirebaseAuthenticationRepository implements AuthenticationRepository {
  FirebaseAuthenticationRepository({
    FirebaseAuth? auth,
    GoogleSignIn? google,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn(),
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final FirebaseFirestore _firestore;

  @override
  Future<void> signIn({required String email, required String password}) async {
    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final User? user = credential.user;
    if (user == null) throw StateError('Authentication returned no user.');
    await _syncUserDocument(user);
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final User? user = credential.user;
    if (user == null) throw StateError('Authentication returned no user.');
    try {
      await user.updateDisplayName(name.trim());
    } on FirebaseAuthException catch (error) {
      // Account creation already succeeded. Do not strand the new account on
      // the form if updating the optional Auth display name is unavailable.
      debugPrint('Auth display name update failed (${error.code}).');
    }
    await _syncUserDocument(user, displayName: name.trim());
  }

  @override
  Future<void> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) {
      throw PlatformException(
        code: GoogleSignIn.kSignInCanceledError,
        message: 'Google Sign In was cancelled',
      );
    }
    final tokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: tokens.idToken,
      accessToken: tokens.accessToken,
    );
    final UserCredential userCredential =
        await _auth.signInWithCredential(credential);
    final User? user = userCredential.user;
    if (user == null) throw StateError('Authentication returned no user.');
    await _syncUserDocument(user);
  }

  Future<void> _syncUserDocument(User user, {String? displayName}) async {
    try {
      await _ensureUserDocument(user, displayName: displayName);
    } on FirebaseException catch (error) {
      // Auth is authoritative for login and registration. Profile creation is
      // retried on the next successful sign-in and must not block navigation.
      debugPrint('Firestore profile sync failed (${error.code}).');
    }
  }

  /// Creates the basic profile once, without replacing data for existing users.
  Future<void> _ensureUserDocument(
    User user, {
    String? displayName,
  }) async {
    final DocumentReference<Map<String, dynamic>> profile =
        _firestore.collection('users').doc(user.uid);
    await _firestore.runTransaction<void>((transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(profile);
      if (snapshot.exists) return;
      transaction.set(profile, <String, Object?>{
        'uid': user.uid,
        'email': user.email,
        'displayName': displayName ?? user.displayName ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> signOut() async {
    await unregisterFamilyPushToken();
    await _auth.signOut();
    try {
      await _google.signOut();
    } catch (_) {
      // Firebase sign-out is authoritative; clear Google session best-effort.
    }
  }
}
