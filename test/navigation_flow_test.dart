import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/data/dummy_pets.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/main_shell.dart';
import 'package:vet_aware_ai/screens/pet_detail_screen.dart';
import 'package:vet_aware_ai/widgets/bottom_nav_bar.dart';

void main() {
  setUp(() {
    petCollection
      ..clear()
      ..addAll(dummyPets);
  });

  testWidgets(
    'Home pet preview opens the matching Pet Profile with its Pet object',
    (WidgetTester tester) async {
      await tester.pumpWidget(_testApp());
      await tester.pumpAndSettle();

      // Bella is one of the static pet previews on Home.
      final bellaPreview = find.text('Bella').last;
      await tester.ensureVisible(bellaPreview);
      await tester.pumpAndSettle();
      await tester.tap(bellaPreview);
      await tester.pumpAndSettle();

      expect(find.text('Pet Profile'), findsOneWidget);
      expect(find.text('Labrador'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The profile back button returns to the Home screen.
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Morning, Haseeb 👋'), findsOneWidget);
    },
  );

  testWidgets('Bottom navigation connects all five main sections',
      (WidgetTester tester) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    final bottomBar = find.byType(BottomNavBar);
    final tabSequence = <(IconData, int)>[
      (Icons.pets_rounded, 1),
      (Icons.medical_services_rounded, 2),
      (Icons.menu_book_rounded, 3),
      (Icons.person_rounded, 4),
      (Icons.home_rounded, 0),
    ];

    for (final (icon, expectedIndex) in tabSequence) {
      await tester.tap(
        find.descendant(of: bottomBar, matching: find.byIcon(icon)),
      );
      await tester.pumpAndSettle();

      final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(stack.index, expectedIndex);
    }
  });

  testWidgets(
    'Added pets remain in memory when detail navigation creates another MainShell',
    (WidgetTester tester) async {
      // Arrange an item created earlier in this app session.
      petCollection.add(
        const Pet(
          name: 'Milo',
          breed: 'Beagle',
          age: 4,
          imagePath: 'assets/images/pet_care_hero.png',
          isVaccinated: false,
          notes: 'Friendly and playful.',
        ),
      );

      await tester.pumpWidget(_testApp(initialIndex: 1));
      await tester.pumpAndSettle();
      expect(find.text('6 companions'), findsOneWidget);

      // Open a profile. Its bottom navigation replaces this route with a new shell.
      await tester.tap(find.text('Bella').first);
      await tester.pumpAndSettle();
      expect(find.text('Pet Profile'), findsOneWidget);

      final detailBottomBar = find.byType(BottomNavBar);
      await tester.tap(
        find.descendant(
          of: detailBottomBar,
          matching: find.byIcon(Icons.menu_book_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        3,
      );

      // Return to Pets in the new shell and verify the same in-memory List.
      final newBottomBar = find.byType(BottomNavBar);
      await tester.tap(
        find.descendant(
          of: newBottomBar,
          matching: find.byIcon(Icons.pets_rounded),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('6 companions'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Milo'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Milo'), findsOneWidget);
    },
  );
}

Widget _testApp({int initialIndex = 0}) {
  return MaterialApp(
    home: MainShell(initialIndex: initialIndex),
    routes: {
      '/pet-profile': (context) {
        final pet = ModalRoute.of(context)!.settings.arguments as Pet;
        return PetProfileScreen(pet: pet);
      },
      '/home': (context) => const MainShell(),
      '/pets': (context) => const MainShell(initialIndex: 1),
      '/check': (context) => const MainShell(initialIndex: 2),
      '/learn': (context) => const MainShell(initialIndex: 3),
      '/profile': (context) => const MainShell(initialIndex: 4),
    },
  );
}