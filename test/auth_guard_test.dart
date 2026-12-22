import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/main.dart';

void main() {
  testWidgets('signed-out user cannot open Home directly', (tester) async {
    await tester.pumpWidget(const VetAwareApp());
    Navigator.of(tester.element(find.textContaining('Know your companion')))
        .pushNamed('/home');
    await tester.pumpAndSettle();
    expect(find.text('Sign In'), findsWidgets);
    expect(find.textContaining('Haseeb'), findsNothing);
  });

  testWidgets('unknown route and missing pet args do not crash', (
    tester,
  ) async {
    await tester.pumpWidget(const VetAwareApp());
    final navigator = Navigator.of(
      tester.element(find.textContaining('Know your companion')),
    );
    navigator.pushNamed('/does-not-exist');
    await tester.pumpAndSettle();
    expect(find.text('That page does not exist.'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    navigator.pushNamed('/pet-profile');
    await tester.pumpAndSettle();
    // Signed out: redirected to login instead of crashing on cast.
    expect(find.text('Sign In'), findsWidgets);
  });
}
