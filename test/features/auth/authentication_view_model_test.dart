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

    test('Given an invalid email, when signing in, then validation fails', () async {
      final model = AuthViewModel(MockAuthenticationRepository());
      model
        ..setEmail('invalid')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: false), isFalse);
      expect(model.state.error, isTrue);
    });

    test('Given valid details, when creating an account, then succeeds', () async {
      final model = AuthViewModel(MockAuthenticationRepository());
      model
        ..setName('Okhati User')
        ..setEmail('user@example.com')
        ..setPassword('secret123');
      expect(await model.submit(createAccount: true), isTrue);
    });
  });
}
