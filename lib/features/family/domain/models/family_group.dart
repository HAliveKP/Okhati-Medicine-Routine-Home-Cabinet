import 'family_member.dart';

class FamilyGroup {
  const FamilyGroup({
    required this.id,
    required this.name,
    required this.members,
    this.myRole = FamilyRole.viewer,
  });

  final String id;
  final String name;
  final List<FamilyGroupMember> members;
  final FamilyRole myRole;
}

class FamilyGroupMember {
  const FamilyGroupMember({
    required this.id,
    required this.name,
    required this.role,
  });

  final String id;
  final String name;
  final FamilyRole role;
}
