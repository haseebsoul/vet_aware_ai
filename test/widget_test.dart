import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/main.dart';
import 'package:vet_aware_ai/screens/landing_screen.dart';

void main() {
  // Smoke test: the app should start on LandingScreen.
  // We check the widget TYPE (not text), so this test
  // stays valid even if the landing page's text changes later.
  testWidgets('App starts on LandingScreen', (WidgetTester tester) async {
    // 1. Launch the whole app.
    await tester.pumpWidget(const VetAwareApp());

    // 2. Wait for animations / layout to finish.
    await tester.pumpAndSettle();

    // 3. Assert LandingScreen is on screen.
    expect(find.byType(LandingScreen), findsOneWidget);
  });
}
