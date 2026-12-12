import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/services/local_auth_service.dart';

void main() {
  setUp(LocalAuthService.resetForTesting);

  test('registers a normalized account and starts a session', () {
    final result = LocalAuthService.register(
      displayName: 'Test User',
      email: '  Test.User@example.com ',
      password: 'StrongPass123',
    );

    expect(result, LocalAuthResult.success);
    expect(LocalAuthService.isAuthenticated, isTrue);
    expect(LocalAuthService.currentUser?.displayName, 'Test User');
    expect(LocalAuthService.currentUser?.email, 'test.user@example.com');
  });

  test('rejects duplicate email addresses without replacing the account', () {
    LocalAuthService.register(
      displayName: 'First User',
      email: 'student@example.com',
      password: 'FirstPass123',
    );
    LocalAuthService.signOut();

    final result = LocalAuthService.register(
      displayName: 'Second User',
      email: ' STUDENT@example.com ',
      password: 'SecondPass123',
    );

    expect(result, LocalAuthResult.emailAlreadyRegistered);
    expect(LocalAuthService.isAuthenticated, isFalse);
    expect(
      LocalAuthService.signIn(
        email: 'student@example.com',
        password: 'FirstPass123',
      ),
      LocalAuthResult.success,
    );
    expect(LocalAuthService.currentUser?.displayName, 'First User');
  });

  test('rejects an unregistered email address', () {
    final result = LocalAuthService.signIn(
      email: 'unknown@example.com',
      password: 'StrongPass123',
    );

    expect(result, LocalAuthResult.accountNotFound);
    expect(LocalAuthService.isAuthenticated, isFalse);
  });

  test('rejects an incorrect password for a registered account', () {
    LocalAuthService.register(
      displayName: 'Test User',
      email: 'student@example.com',
      password: 'StrongPass123',
    );
    LocalAuthService.signOut();

    final result = LocalAuthService.signIn(
      email: 'student@example.com',
      password: 'WrongPass123',
    );

    expect(result, LocalAuthResult.incorrectPassword);
    expect(LocalAuthService.isAuthenticated, isFalse);
  });

  test('accepts only the matching registered credentials', () {
    LocalAuthService.register(
      displayName: 'Test User',
      email: 'student@example.com',
      password: 'StrongPass123',
    );
    LocalAuthService.signOut();

    final result = LocalAuthService.signIn(
      email: 'STUDENT@example.com',
      password: 'StrongPass123',
    );

    expect(result, LocalAuthResult.success);
    expect(LocalAuthService.isAuthenticated, isTrue);
    expect(LocalAuthService.currentUser?.email, 'student@example.com');
  });

  test('logout clears only the signed-in session', () {
    LocalAuthService.register(
      displayName: 'Test User',
      email: 'student@example.com',
      password: 'StrongPass123',
    );

    LocalAuthService.signOut();

    expect(LocalAuthService.isAuthenticated, isFalse);
    expect(LocalAuthService.currentUser, isNull);
    expect(
      LocalAuthService.signIn(
        email: 'student@example.com',
        password: 'StrongPass123',
      ),
      LocalAuthResult.success,
    );
  });

  test('rejects invalid account data at the service boundary', () {
    expect(
      LocalAuthService.register(
        displayName: '',
        email: 'student@example.com',
        password: 'StrongPass123',
      ),
      LocalAuthResult.invalidName,
    );
    expect(
      LocalAuthService.register(
        displayName: 'Test User',
        email: 'not-an-email',
        password: 'StrongPass123',
      ),
      LocalAuthResult.invalidEmail,
    );
    expect(
      LocalAuthService.register(
        displayName: 'Test User',
        email: 'student@example.com',
        password: 'short',
      ),
      LocalAuthResult.invalidPassword,
    );
  });
}
