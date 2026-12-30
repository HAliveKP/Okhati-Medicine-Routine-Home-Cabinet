import '../models/family_member.dart';

class FamilyInvite {
  const FamilyInvite({
    required this.code,
    required this.familyId,
    required this.role,
    required this.expiresAt,
  });

  final String code;
  final String familyId;
  final FamilyRole role;
  final DateTime expiresAt;
}

abstract interface class InviteRepository {
  Future<FamilyInvite> createInvite(FamilyRole role);
  Future<void> redeemInvite(String code);
}

class InviteRepositoryException implements Exception {
  const InviteRepositoryException(this.code);
  final String code;
}
