import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/services/auth_repository.dart';
import 'package:rx_events/services/password_policy.dart';

void main() {
  group('PasswordPolicy', () {
    test('accepts exactly eight characters without digits', () {
      expect(PasswordPolicy.isValid('Abcdef!g'), isTrue);
    });

    test('allows digits without requiring a minimum number', () {
      expect(PasswordPolicy.isValid('Abcdef!1'), isTrue);
    });

    test('rejects fewer than eight characters', () {
      expect(PasswordPolicy.isValid('Abcde!g'), isFalse);
    });

    test('requires an ASCII uppercase letter', () {
      expect(PasswordPolicy.isValid('abcdef!g'), isFalse);
    });

    test('requires an ASCII lowercase letter', () {
      expect(PasswordPolicy.isValid('ABCDEF!G'), isFalse);
    });

    test('requires a special character', () {
      expect(PasswordPolicy.isValid('Abcdef12'), isFalse);
    });

    test('does not treat whitespace alone as a special character', () {
      expect(PasswordPolicy.isValid('A bcdefg'), isFalse);
    });

    test('rejects invalid passwords in the Auth sign-up repository', () {
      expect(
        () => AuthRepository().signUp(
          email: 'organizer@example.com',
          password: 'weak',
          displayName: 'Organizer',
        ),
        throwsArgumentError,
      );
    });

    test('rejects invalid passwords in the Auth update repository', () {
      expect(
        () => AuthRepository().updatePassword('weak'),
        throwsArgumentError,
      );
    });

    test('checks a changed password before reauthenticating', () async {
      await expectLater(
        AuthRepository().changePassword(
          currentPassword: 'unused',
          newPassword: 'weak',
        ),
        throwsArgumentError,
      );
    });
  });
}
