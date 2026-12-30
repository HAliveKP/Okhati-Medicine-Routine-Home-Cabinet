/// Shared Firestore collection and document paths for family groups.
abstract final class FamilyPaths {
  static const families = 'families';
  static const users = 'users';
  static const members = 'members';

  static String family(String id) => '$families/$id';
  static String member(String familyId, String userId) =>
      '${family(familyId)}/$members/$userId';
  static String user(String id) => '$users/$id';
}
