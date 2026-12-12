import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vet_aware_ai/screens/login_screen.dart';
import 'package:vet_aware_ai/screens/sign_up_screen.dart';
import 'package:vet_aware_ai/services/local_auth_service.dart';

void main() {
  setUp(LocalAuthService.resetForTesting);

  testWidgets('Sign in rejects empty and malformed credentials', (tester) async {
    await tester.pumpWidget(_testLoginApp());

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final signInButton = find.widgetWithText(ElevatedButton, 'Sign In');
    await tester.ensureVisible(signInButton);
    await tester.pumpAndSettle();
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(find.text('Demo dashboard'), findsNothing);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'not-an-email');
    await tester.enterText(fields.at(1), 'short');
    await tester.ensureVisible(signInButton);
    await tester.pumpAndSettle();
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
    expect(find.text('Demo dashboard'), findsNothing);
  });

  testWidgets('Sign in rejects a valid-looking but unregistered account',
      (tester) async {
    await tester.pumpWidget(_testLoginApp());

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'notregistered@example.com');
    await tester.enterText(fields.at(1), 'StrongPass123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.text('Account not found. Please sign up first.'),
      findsOneWidget,
    );
    expect(find.text('Demo dashboard'), findsNothing);
  });

  testWidgets('Sign in rejects an incorrect password', (tester) async {
    LocalAuthService.register(
      displayName: 'Test User',
      email: 'student@example.com',
      password: 'StrongPass123',
    );
    LocalAuthService.signOut();

    await tester.pumpWidget(_testLoginApp());
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'student@example.com');
    await tester.enterText(fields.at(1), 'WrongPass123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect password. Try again.'), findsOneWidget);
    expect(find.text('Demo dashboard'), findsNothing);
  });

  testWidgets('Sign in accepts only the registered email and password',
      (tester) async {
    LocalAuthService.register(
      displayName: 'Test User',
      email: 'student@example.com',
      password: 'StrongPass123',
    );
    LocalAuthService.signOut();

    await tester.pumpWidget(_testLoginApp());
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'STUDENT@example.com');
    await tester.enterText(fields.at(1), 'StrongPass123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Demo dashboard'), findsOneWidget);
  });

  testWidgets('Sign up validates all fields and matching passwords',
      (tester) async {
    await tester.pumpWidget(_testSignUpApp());

    final signUpButton = find.widgetWithText(ElevatedButton, 'Sign Up');
    await tester.ensureVisible(signUpButton);
    await tester.pumpAndSettle();
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);
    expect(find.text('Confirm your password.'), findsOneWidget);
    expect(find.text('Demo dashboard'), findsNothing);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test User');
    await tester.enterText(fields.at(1), 'student@example.com');
    await tester.enterText(fields.at(2), 'StrongPass123');
    await tester.enterText(fields.at(3), 'DifferentPass123');
    await tester.ensureVisible(signUpButton);
    await tester.pumpAndSettle();
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(find.text('Demo dashboard'), findsNothing);
  });

  testWidgets('successful sign up creates the account and starts a session',
      (tester) async {
    await tester.pumpWidget(_testSignUpApp());

    final fields = find.byType(TextFormField);
    await tester.ensureVisible(fields.first);
    await tester.enterText(fields.at(0), 'Test User');
    await tester.enterText(fields.at(1), 'student@example.com');
    await tester.enterText(fields.at(2), 'StrongPass123');
    await tester.enterText(fields.at(3), 'StrongPass123');

    final signUpButton = find.widgetWithText(ElevatedButton, 'Sign Up');
    await tester.ensureVisible(signUpButton);
    await tester.pumpAndSettle();
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(find.text('Demo dashboard'), findsOneWidget);
    expect(LocalAuthService.isAuthenticated, isTrue);
    expect(LocalAuthService.currentUser?.displayName, 'Test User');
  });

  testWidgets('sign up rejects a duplicate email address', (tester) async {
    LocalAuthService.register(
      displayName: 'First User',
      email: 'student@example.com',
      password: 'FirstPass123',
    );
    LocalAuthService.signOut();

    await tester.pumpWidget(_testSignUpApp());

    final fields = find.byType(TextFormField);
    await tester.ensureVisible(fields.first);
    await tester.enterText(fields.at(0), 'Second User');
    await tester.enterText(fields.at(1), 'STUDENT@example.com');
    await tester.enterText(fields.at(2), 'SecondPass123');
    await tester.enterText(fields.at(3), 'SecondPass123');

    final signUpButton = find.widgetWithText(ElevatedButton, 'Sign Up');
    await tester.ensureVisible(signUpButton);
    await tester.pumpAndSettle();
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(
      find.text('An account with this email already exists. Sign in instead.'),
      findsOneWidget,
    );
    expect(find.text('Demo dashboard'), findsNothing);
  });
}

Widget _testLoginApp() {
  return MaterialApp(
    home: const LoginScreen(),
    routes: {
      '/home': (_) => const Scaffold(body: Text('Demo dashboard')),
      '/signup': (_) => const SignUpScreen(),
    },
  );
}

Widget _testSignUpApp() {
  return MaterialApp(
    home: const SignUpScreen(),
    routes: {
      '/home': (_) => const Scaffold(body: Text('Demo dashboard')),
      '/login': (_) => const LoginScreen(),
    },
  );
}
