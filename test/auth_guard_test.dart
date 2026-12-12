import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/main.dart';
import 'package:vet_aware_ai/services/local_auth_service.dart';

void main() {
  setUp(LocalAuthService.resetForTesting);

  testWidgets('a signed-out user cannot open the Home route directly',
      (tester) async {
    await tester.pumpWidget(const VetAwareApp());

    Navigator.of(tester.element(find.text('Get Started'))).pushNamed('/home');
    await tester.pumpAndSettle();

    // Protected route must show login, not the main dashboard.
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Morning, Haseeb 👋'), findsNothing);
  });

  testWidgets('a signed-in user can open the Home route', (tester) async {
    LocalAuthService.register(
      displayName: 'Test User',
      email: 'student@example.com',
      password: 'StrongPass123',
    );

    await tester.pumpWidget(const VetAwareApp());
    Navigator.of(tester.element(find.text('Get Started'))).pushNamed('/home');
    await tester.pumpAndSettle();

    expect(find.text('Morning, Haseeb 👋'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });
}
