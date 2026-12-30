import '../models/family_group.dart';

abstract interface class FamilyGroupRepository {
  Stream<FamilyGroup?> watchMyGroup();
  Future<void> createGroup(String name);
}
