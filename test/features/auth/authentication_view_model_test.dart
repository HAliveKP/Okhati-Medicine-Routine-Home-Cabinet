import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/auth/data/mock_authentication_repository.dart';
import 'package:okhati/features/auth/presentation/viewmodels/auth_view_model.dart';

void main() {
  group('AuthViewModel', () {
    test('Given valid credentials, when signing in, then succeeds', () async {
      final model = AuthViewModel(MockAuthenticationRepository());
      model
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: false), isTrue);
      expect(model.state.isSubmitting, isFalse);
      expect(model.state.error, isFalse);
    });

    test('Given an invalid email, when signing in, then validation fails',
        () async {
      final model = AuthViewModel(MockAuthenticationRepository());
      model
        ..setEmail('invalid')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: false), isFalse);
      expect(model.state.error, isTrue);
    });

    test('Given valid details, when creating an account, then succeeds',
        () async {
      final model = AuthViewModel(MockAuthenticationRepository());
      model
        ..setName('Okhati User')
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: true), isTrue);
    });

    test('wrong password is reported as invalid credentials', () async {
      final model = AuthViewModel(
        _FailingAuthenticationRepository(
          FirebaseAuthException(code: 'wrong-password'),
        ),
      );
      model
        ..setEmail('user@example.com')
        ..setPassword('incorrect');
      expect(await model.submit(createAccount: false), isFalse);
      expect(model.state.errorMessage, 'invalidCredentials');
      expect(model.state.isSubmitting, isFalse);
    });

    test('unknown email is reported as invalid credentials', () async {
      final model = AuthViewModel(
        _FailingAuthenticationRepository(
          FirebaseAuthException(code: 'user-not-found'),
        ),
      );
      model
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: false), isFalse);
      expect(model.state.errorMessage, 'invalidCredentials');
    });

    test('Firebase weak-password failure is shown on registration', () async {
      final model = AuthViewModel(
        _FailingAuthenticationRepository(
          FirebaseAuthException(code: 'weak-password'),
        ),
      );
      model
        ..setName('Okhati User')
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: true), isFalse);
      expect(model.state.errorMessage, 'weakPassword');
      expect(model.state.isSubmitting, isFalse);
    });

    test('duplicate registration is reported without a false success',
        () async {
      final model = AuthViewModel(
        _FailingAuthenticationRepository(
          FirebaseAuthException(code: 'email-already-in-use'),
        ),
      );
      model
        ..setName('Okhati User')
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: true), isFalse);
      expect(model.state.errorMessage, 'emailInUse');
      expect(model.state.isSubmitting, isFalse);
    });

    test('network authentication failures return an error state', () async {
      final model = AuthViewModel(
        _FailingAuthenticationRepository(
          FirebaseAuthException(code: 'network-request-failed'),
        ),
      );
      model
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: false), isFalse);
      expect(model.state.errorMessage, 'network');
      expect(model.state.isSubmitting, isFalse);
    });
  });
}

class _FailingAuthenticationRepository extends MockAuthenticationRepository {
  _FailingAuthenticationRepository(this.error);
  final Object error;

  @override
  Future<void> signIn({required String email, required String password}) async {
    throw error;
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    throw error;
  }
}
