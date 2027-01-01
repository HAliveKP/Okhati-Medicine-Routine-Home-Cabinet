class ManagedProfile {
  const ManagedProfile({
    required this.id,
    required this.familyId,
    required this.name,
    required this.relationship,
    this.avatar = 'initials',
  });

  final String id;
  final String familyId;
  final String name;
  final String relationship;
  final String avatar;

  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  Map<String, dynamic> toMap() => {
        'name': name,
        'relationship': relationship,
        'avatar': avatar,
      };

  factory ManagedProfile.fromMap(
    String id,
    String familyId,
    Map<String, dynamic> map,
  ) =>
      ManagedProfile(
        id: id,
        familyId: familyId,
        name: map['name'] as String? ?? '',
        relationship: map['relationship'] as String? ?? '',
        avatar: map['avatar'] as String? ?? 'initials',
      );
}
