import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/main.dart';

void main() {
  testWidgets('a signed-out user cannot open the Home route directly',
      (tester) async {
    await tester.pumpWidget(const VetAwareApp());

    Navigator.of(tester.element(find.text('Get Started'))).pushNamed('/home');
    await tester.pumpAndSettle();

    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Morning, Haseeb 👋'), findsNothing);
  });
}
