import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/models/family_group.dart';
import '../domain/models/family_member.dart';
import '../domain/repositories/family_group_repository.dart';
import 'family_group_paths.dart';

class FirebaseFamilyGroupRepository implements FamilyGroupRepository {
  FirebaseFamilyGroupRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  Stream<FamilyGroup?> watchMyGroup() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream<FamilyGroup?>.value(null);
    late StreamController<FamilyGroup?> controller;
    StreamSubscription<dynamic>? userSub, groupSub, membersSub;
    String? currentId;
    Map<String, dynamic>? group;
    List<FamilyGroupMember>? members;
    void emit() {
      if (currentId == null || group == null || members == null) return;
      controller.add(
        FamilyGroup(
          id: currentId!,
          name: group!['name'] as String? ?? '',
          members: members!,
          myRole:
              members!.where((member) => member.id == uid).firstOrNull?.role ??
                  FamilyRole.viewer,
        ),
      );
    }

    controller = StreamController<FamilyGroup?>(
      onListen: () {
        userSub = _db.doc(FamilyGroupPaths.user(uid)).snapshots().listen(
          (user) {
            final id = user.data()?['familyId'] as String?;
            if (id == currentId && id != null) return;
            unawaited(groupSub?.cancel());
            unawaited(membersSub?.cancel());
            currentId = id == null || id.isEmpty ? null : id;
            group = null;
            members = null;
            if (currentId == null) {
              controller.add(null);
              return;
            }
            final groupId = currentId!;
            groupSub =
                _db.doc(FamilyGroupPaths.family(groupId)).snapshots().listen(
              (snapshot) {
                if (currentId != groupId) return;
                group = snapshot.data();
                if (group == null) {
                  controller.add(null);
                } else {
                  emit();
                }
              },
              onError: controller.addError,
            );
            membersSub = _db
                .collection(
                  '${FamilyGroupPaths.family(groupId)}/${FamilyGroupPaths.members}',
                )
                .snapshots()
                .listen(
              (snapshot) {
                if (currentId != groupId) return;
                members = snapshot.docs.map((member) {
                  final data = member.data();
                  return FamilyGroupMember(
                    id: member.id,
                    name: (data['displayName'] as String?)?.trim().isNotEmpty ==
                            true
                        ? (data['displayName'] as String).trim()
                        : member.id,
                    role: FamilyRole.values
                            .where((role) => role.name == data['role'])
                            .firstOrNull ??
                        FamilyRole.viewer,
                  );
                }).toList(growable: false);
                emit();
              },
              onError: controller.addError,
            );
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await userSub?.cancel();
        await groupSub?.cancel();
        await membersSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> createGroup(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in required');
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name);
    final group = _db.collection(FamilyGroupPaths.families).doc();
    final userRef = _db.doc(FamilyGroupPaths.user(user.uid));
    await _db.runTransaction<void>((transaction) async {
      final existing = await transaction.get(userRef);
      if ((existing.data()?['familyId'] as String?)?.isNotEmpty == true ||
          (existing.data()?['ownedFamilyId'] as String?)?.isNotEmpty == true) {
        throw StateError('A family group already exists');
      }
      transaction.set(group, {
        'name': trimmed,
        'ownerId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(_db.doc(FamilyGroupPaths.member(group.id, user.uid)), {
        'name': user.displayName ?? user.email ?? user.uid,
        'role': FamilyRole.owner.name,
      });
      transaction.set(
        userRef,
        {'familyId': group.id, 'ownedFamilyId': group.id},
        SetOptions(merge: true),
      );
    });
  }
}
