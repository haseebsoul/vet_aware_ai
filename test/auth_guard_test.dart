import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/main.dart';
import 'package:vet_aware_ai/screens/welcome_screen.dart';

void main() {
  testWidgets('signed-out user cannot open Home directly', (tester) async {
    await tester.pumpWidget(const VetAwareApp());
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);

    Navigator.of(tester.element(find.byType(WelcomeScreen))).pushNamed('/home');
    await tester.pumpAndSettle();

    // Guard redirects back to the welcome entry; Home never renders.
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Pet owner'), findsOneWidget);
    expect(find.textContaining('Haseeb'), findsNothing);
  });

  testWidgets('unknown route and missing pet args do not crash', (
    tester,
  ) async {
    await tester.pumpWidget(const VetAwareApp());
    await tester.pumpAndSettle();
    final navigator = Navigator.of(tester.element(find.byType(WelcomeScreen)));
    navigator.pushNamed('/does-not-exist');
    await tester.pumpAndSettle();
    expect(find.text('That page does not exist.'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    navigator.pushNamed('/pet-profile');
    await tester.pumpAndSettle();
    // Signed out: redirected to the welcome entry instead of
    // crashing on a missing-arguments cast.
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
