abstract interface class AuthenticationRepository {
  Future<void> signIn({required String email, required String password});
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signInWithGoogle();
  Future<void> signOut();
}
