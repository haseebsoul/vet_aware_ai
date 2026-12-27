import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/main.dart';
import 'package:vet_aware_ai/screens/welcome_screen.dart';

void main() {
  // Smoke test: the universal entry at `/` is the welcome screen for
  // signed-out users. We check the widget TYPE (not text), so this
  // test stays valid even if the welcome copy changes later.
  testWidgets('App starts on WelcomeScreen when signed out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VetAwareApp());
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
