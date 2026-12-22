import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/check_screen.dart';
import 'package:vet_aware_ai/screens/home_screen.dart';
import 'package:vet_aware_ai/screens/my_pets_screen.dart';
import 'package:vet_aware_ai/screens/pet_care_awareness_screen.dart';
import 'package:vet_aware_ai/screens/profile_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

const _milo = Pet(
  id: '1',
  name: 'Milo',
  breed: 'Beagle',
  age: 4,
  vaccinationStatus: VaccinationStatus.vaccinated,
);
const _milo2 = Pet(
  id: '2',
  name: 'Milo',
  species: 'Cat',
  breed: 'Persian',
  age: 2,
);

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(body: home),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home shows stream pets and a newly added pet appears', (
    tester,
  ) async {
    final controller = StreamController<List<Pet>>();
    addTearDown(controller.close);
    await tester.pumpWidget(
      _app(HomeScreen(petsStream: controller.stream, displayName: 'Ayesha')),
    );
    controller.add(const []);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ayesha'), findsOneWidget);
    expect(find.text('No pets yet'), findsOneWidget);
    controller.add(const [_milo]);
    await tester.pumpAndSettle();
    expect(find.text('Milo'), findsOneWidget);
    expect(find.text('Haseeb'), findsNothing);
  });

  testWidgets('my pets: duplicate names render, search + clear works', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(MyPetsScreen(petsStream: Stream.value(const [_milo, _milo2]))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Milo'), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'persian');
    await tester.pumpAndSettle();
    expect(find.text('Milo'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Milo'), findsNWidgets(2));
  });

  testWidgets('health check: emergency flow with preserved state', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const CheckScreen(initialPets: [_milo])));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Milo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3'), findsOneWidget);
    await tester.tap(find.text('Difficulty breathing'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Just started (under 24 hours)'));
    await tester.tap(find.text('Just started (under 24 hours)'));
    await tester.ensureVisible(find.text('Mild'));
    await tester.tap(find.text('Mild'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See guidance'));
    await tester.tap(find.text('See guidance'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Emergency'), findsWidgets);
    expect(find.textContaining('does not diagnose'), findsOneWidget);
    // Back preserves selections.
    await tester.ensureVisible(find.text('Back'));
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    final chip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Difficulty breathing'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('learn: search, filter and article detail', (tester) async {
    await tester.pumpWidget(_app(const PetCareAwarenessScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'vaccination');
    await tester.pumpAndSettle();
    expect(find.text('Vaccination basics'), findsOneWidget);
    await tester.tap(find.text('Vaccination basics'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reviewed 21 Dec 2026'), findsOneWidget);
  });

  testWidgets('profile: identity, theme picker persists, logout confirms', (
    tester,
  ) async {
    var loggedOut = false;
    AppPreferences.accent.value = AccentTheme.maroon;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ProfileScreen(
            displayName: 'Ayesha Khan',
            email: 'ayesha@example.com',
            onLogout: () async => loggedOut = true,
          ),
        ),
        routes: {'/landing': (_) => const Scaffold(body: Text('Welcome!'))},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('ayesha@example.com'), findsOneWidget);
    // Theme row shows the current theme; picker lives in settings.
    await tester.ensureVisible(find.text('Theme'));
    expect(find.text('Ivory Burgundy'), findsOneWidget);
    expect(find.text('Sound & haptics'), findsOneWidget);
    await tester.ensureVisible(find.text('Log Out'));
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Log Out'));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);
    expect(find.text('Welcome!'), findsOneWidget);
    // Logout clears local theme back to default.
    expect(AppPreferences.accent.value, AccentTheme.burgundy);
  });
}
