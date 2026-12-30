import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/authentication_repository.dart';

class AuthState {
  const AuthState({
    this.name = '',
    this.email = '',
    this.password = '',
    this.accepted = true,
    this.passwordVisible = false,
    this.errorMessage,
    this.isSubmitting = false,
  });
  final String name;
  final String email;
  final String password;
  final bool accepted;
  final bool passwordVisible;
  final String? errorMessage;
  bool get error => errorMessage != null;
  final bool isSubmitting;

  AuthState copyWith({
    String? name,
    String? email,
    String? password,
    bool? accepted,
    bool? passwordVisible,
    String? errorMessage,
    bool clearError = false,
    bool? isSubmitting,
  }) =>
      AuthState(
        name: name ?? this.name,
        email: email ?? this.email,
        password: password ?? this.password,
        accepted: accepted ?? this.accepted,
        passwordVisible: passwordVisible ?? this.passwordVisible,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
        isSubmitting: isSubmitting ?? this.isSubmitting,
      );
}

class AuthViewModel extends StateNotifier<AuthState> {
  AuthViewModel(this._repository) : super(const AuthState());
  final AuthenticationRepository _repository;

  void setName(String value) =>
      state = state.copyWith(name: value, clearError: true);
  void setEmail(String value) =>
      state = state.copyWith(email: value, clearError: true);
  void setPassword(String value) =>
      state = state.copyWith(password: value, clearError: true);
  void setAccepted(bool value) => state = state.copyWith(accepted: value);
  void togglePasswordVisibility() =>
      state = state.copyWith(passwordVisible: !state.passwordVisible);

  Future<bool> signInWithGoogle() async {
    if (state.isSubmitting) return false;
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.signInWithGoogle();
      state = state.copyWith(isSubmitting: false);
      return true;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _errorMessage(error),
      );
      return false;
    }
  }

  Future<bool> submit({required bool createAccount}) async {
    final bool validEmail = RegExp(r'^.+@.+\..+$').hasMatch(state.email.trim());
    final bool valid = validEmail &&
        (createAccount
            ? state.password.length >= 8
            : state.password.isNotEmpty) &&
        (!createAccount || (state.name.trim().isNotEmpty && state.accepted));
    if (!valid) {
      state = state.copyWith(errorMessage: _AuthError.invalidInput.name);
      return false;
    }
    if (state.isSubmitting) return false;
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      if (createAccount) {
        await _repository.createAccount(
          name: state.name.trim(),
          email: state.email.trim(),
          password: state.password,
        );
      } else {
        await _repository.signIn(
          email: state.email.trim(),
          password: state.password,
        );
      }
      state = state.copyWith(isSubmitting: false);
      return true;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _errorMessage(error),
      );
      return false;
    }
  }

  String _errorMessage(Object error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => _AuthError.invalidEmail.name,
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          _AuthError.invalidCredentials.name,
        'email-already-in-use' => _AuthError.emailInUse.name,
        'weak-password' => _AuthError.weakPassword.name,
        'network-request-failed' => _AuthError.network.name,
        'too-many-requests' => _AuthError.tooManyRequests.name,
        'account-exists-with-different-credential' =>
          _AuthError.providerConflict.name,
        _ => _AuthError.generic.name,
      };
    }
    if (error is PlatformException) {
      return error.code == GoogleSignIn.kSignInCanceledError
          ? _AuthError.cancelled.name
          : _AuthError.google.name;
    }
    return _AuthError.generic.name;
  }
}

enum _AuthError {
  invalidInput,
  invalidEmail,
  invalidCredentials,
  emailInUse,
  weakPassword,
  network,
  tooManyRequests,
  providerConflict,
  cancelled,
  google,
  generic,
}

final authRepositoryProvider = Provider<AuthenticationRepository>(
  (ref) => throw StateError(
    'AuthenticationRepository must be provided by the app composition root.',
  ),
);
final authViewModelProvider = StateNotifierProvider<AuthViewModel, AuthState>(
  (ref) => AuthViewModel(ref.watch(authRepositoryProvider)),
);
