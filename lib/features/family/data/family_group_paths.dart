/// Firestore paths used by the family group repository.
abstract final class FamilyGroupPaths {
  static const families = 'families';
  static const members = 'members';
  static String family(String id) => '$families/$id';
  static String member(String familyId, String userId) =>
      '${family(familyId)}/$members/$userId';
  static String user(String id) => 'users/$id';
}
