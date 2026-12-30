import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/models/family_member.dart';
import '../../domain/repositories/invite_repository.dart';

class InviteState {
  const InviteState({
    this.role = FamilyRole.viewer,
    this.invite,
    this.isLoading = false,
    this.errorCode,
    this.joined = false,
  });

  final FamilyRole role;
  final FamilyInvite? invite;
  final bool isLoading;
  final String? errorCode;
  final bool joined;

  InviteState copyWith({
    FamilyRole? role,
    FamilyInvite? invite,
    bool? isLoading,
    String? errorCode,
    bool clearError = false,
    bool? joined,
  }) =>
      InviteState(
        role: role ?? this.role,
        invite: invite ?? this.invite,
        isLoading: isLoading ?? this.isLoading,
        errorCode: clearError ? null : errorCode ?? this.errorCode,
        joined: joined ?? this.joined,
      );
}

class InviteViewModel extends StateNotifier<InviteState> {
  InviteViewModel(this._repository) : super(const InviteState());

  final InviteRepository _repository;

  void selectRole(FamilyRole role) =>
      state = state.copyWith(role: role, clearError: true);

  Future<void> createInvite() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final FamilyInvite invite = await _repository.createInvite(state.role);
      state = state.copyWith(isLoading: false, invite: invite);
    } on InviteRepositoryException catch (error) {
      state = state.copyWith(isLoading: false, errorCode: error.code);
    } on Object {
      state = state.copyWith(isLoading: false, errorCode: 'unknown');
    }
  }

  Future<bool> redeemInvite(String code) async {
    if (state.isLoading) return false;
    state = state.copyWith(isLoading: true, clearError: true, joined: false);
    try {
      await _repository.redeemInvite(code);
      state = state.copyWith(isLoading: false, joined: true);
      return true;
    } on InviteRepositoryException catch (error) {
      state = state.copyWith(isLoading: false, errorCode: error.code);
      return false;
    } on Object {
      state = state.copyWith(isLoading: false, errorCode: 'unknown');
      return false;
    }
  }
}

final inviteViewModelProvider =
    StateNotifierProvider<InviteViewModel, InviteState>(
        (ref) => InviteViewModel(ref.watch(inviteRepositoryProvider)));
