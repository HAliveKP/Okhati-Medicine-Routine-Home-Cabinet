import '../models/managed_profile.dart';

abstract interface class ProfileRepository {
  Stream<List<ManagedProfile>> watch(String familyId);
  Future<ManagedProfile> create({
    required String familyId,
    required String name,
    required String relationship,
    String avatar = 'initials',
  });
}
