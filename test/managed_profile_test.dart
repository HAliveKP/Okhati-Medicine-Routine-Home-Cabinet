import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/family/domain/models/managed_profile.dart';
import 'package:okhati/features/family/domain/repositories/profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  final profiles = <ManagedProfile>[];
  @override
  Stream<List<ManagedProfile>> watch(String familyId) =>
      Stream.value(profiles.where((p) => p.familyId == familyId).toList());
  @override
  Future<ManagedProfile> create({
    required String familyId,
    required String name,
    required String relationship,
    String avatar = 'initials',
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('name');
    final profile = ManagedProfile(
      id: '${profiles.length}',
      familyId: familyId,
      name: name.trim(),
      relationship: relationship,
      avatar: avatar,
    );
    profiles.add(profile);
    return profile;
  }
}

void main() {
  test('creates and watches a profile within its family', () async {
    final repository = FakeProfileRepository();
    await expectLater(
      repository.create(familyId: 'f', name: '  ', relationship: 'Parent'),
      throwsArgumentError,
    );
    final profile = await repository.create(
      familyId: 'f',
      name: ' Maya Parent ',
      relationship: 'Parent',
    );
    expect(profile.initials, 'MP');
    expect(await repository.watch('f').first, [profile]);
    expect(await repository.watch('other').first, isEmpty);
  });
}
