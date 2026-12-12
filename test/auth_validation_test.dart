import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vet_aware_ai/screens/login_screen.dart';
import 'package:vet_aware_ai/screens/sign_up_screen.dart';

void main() {
  testWidgets('Sign in rejects empty and malformed credentials', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const LoginScreen(),
        routes: {
          '/home': (_) => const Scaffold(body: Text('Demo dashboard')),
          '/signup': (_) => const SignUpScreen(),
        },
      ),
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(find.text('Demo dashboard'), findsNothing);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'not-an-email');
    await tester.enterText(fields.at(1), 'short');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
    expect(find.text('Demo dashboard'), findsNothing);
  });

  testWidgets('Sign in proceeds only after local validation succeeds',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const LoginScreen(),
        routes: {
          '/home': (_) => const Scaffold(body: Text('Demo dashboard')),
          '/signup': (_) => const SignUpScreen(),
        },
      ),
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'student@example.com');
    await tester.enterText(fields.at(1), 'StrongPass123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Demo dashboard'), findsOneWidget);
  });

  testWidgets('Sign up validates all fields and matching passwords',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const SignUpScreen(),
        routes: {
          '/home': (_) => const Scaffold(body: Text('Demo dashboard')),
          '/login': (_) => const LoginScreen(),
        },
      ),
    );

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
}
