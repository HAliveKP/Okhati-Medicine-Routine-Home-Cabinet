import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/family/domain/models/family_member.dart';
import 'package:okhati/features/family/domain/repositories/invite_repository.dart';
import 'package:okhati/features/family/presentation/viewmodels/invite_view_model.dart';

void main() {
  test('creates an invite with the selected role and expiry', () async {
    final _FakeInviteRepository repository = _FakeInviteRepository();
    final InviteViewModel model = InviteViewModel(repository);
    model.selectRole(FamilyRole.editor);

    await model.createInvite();

    expect(repository.createdRole, FamilyRole.editor);
    expect(model.state.invite?.code, '483920');
    expect(model.state.invite?.role, FamilyRole.editor);
  });

  test('reports redemption failures without joining', () async {
    final _FakeInviteRepository repository = _FakeInviteRepository()
      ..redeemError = const InviteRepositoryException('deadline-exceeded');
    final InviteViewModel model = InviteViewModel(repository);

    expect(await model.redeemInvite('483920'), isFalse);
    expect(repository.redeemedCode, '483920');
    expect(model.state.joined, isFalse);
    expect(model.state.errorCode, 'deadline-exceeded');
  });

  test('successful redemption updates joined state', () async {
    final InviteViewModel model = InviteViewModel(_FakeInviteRepository());

    expect(await model.redeemInvite('483920'), isTrue);
    expect(model.state.joined, isTrue);
  });
}

class _FakeInviteRepository implements InviteRepository {
  FamilyRole? createdRole;
  String? redeemedCode;
  Object? redeemError;

  @override
  Future<FamilyInvite> createInvite(FamilyRole role) async {
    createdRole = role;
    return FamilyInvite(
      code: '483920',
      familyId: 'family-1',
      role: role,
      expiresAt: DateTime(2027, 1, 1),
    );
  }

  @override
  Future<void> redeemInvite(String code) async {
    redeemedCode = code;
    if (redeemError case final Object error) throw error;
  }
}
