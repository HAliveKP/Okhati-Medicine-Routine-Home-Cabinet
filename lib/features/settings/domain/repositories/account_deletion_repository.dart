abstract interface class AccountDeletionRepository {
  bool get requiresPasswordReauthentication;

  Future<void> deleteAccount({String? password});
}

enum AccountDeletionFailure {
  signedOut,
  transferFamilyOwnership,
  reauthenticationRequired,
  failed,
}

class AccountDeletionException implements Exception {
  const AccountDeletionException(this.failure);

  final AccountDeletionFailure failure;
}
