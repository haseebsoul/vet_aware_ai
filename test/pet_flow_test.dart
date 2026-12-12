import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/data/dummy_pets.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/add_pet_screen.dart';
import 'package:vet_aware_ai/screens/my_pets_screen.dart';
import 'package:vet_aware_ai/screens/pet_detail_screen.dart';

void main() {
  // Keep every widget test independent while the app uses a shared List.
  setUp(() {
    petCollection
      ..clear()
      ..addAll(dummyPets);
  });
  testWidgets(
    'Add Pet returns a Pet, updates the list, and opens its detail screen',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const MyPetsScreen(),
          routes: {
            '/pet-profile': (context) {
              final pet =
                  ModalRoute.of(context)!.settings.arguments as Pet;
              return PetProfileScreen(pet: pet);
            },
          },
        ),
      );
      await tester.pumpAndSettle();

      // The five starter entities are displayed from the in-memory List.
      expect(find.text('5 companions'), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.text('Bella'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);

      // Open Add Pet and make its button visible before tapping.
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      final addPetButton = find.widgetWithText(ElevatedButton, 'Add Pet');
      await tester.ensureVisible(addPetButton);
      await tester.pumpAndSettle();
      await tester.tap(addPetButton);
      await tester.pumpAndSettle();

      // Complete the three validated fields and optional notes.
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));
      await tester.enterText(fields.at(0), 'Milo');
      await tester.enterText(fields.at(1), 'Beagle');
      await tester.enterText(fields.at(2), '4');
      await tester.enterText(fields.at(3), 'Friendly and playful.');

      final savePetButton = find.widgetWithText(ElevatedButton, 'Save Pet');
      await tester.ensureVisible(savePetButton);
      await tester.pumpAndSettle();
      await tester.tap(savePetButton);
      await tester.pumpAndSettle();

      // Navigator.pop returns the Pet; setState updates the visible List.
      expect(find.text('6 companions'), findsOneWidget);
      expect(find.text('Milo was added to your pets.'), findsOneWidget);

      // The new card is appended after the starter pets, so scroll the lazy
      // ListView until its builder creates the final item.
      await tester.scrollUntilVisible(
        find.text('Milo'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Milo'), findsOneWidget);

      // The selected Pet is passed to the detail route.
      await tester.tap(find.text('Milo'));
      await tester.pumpAndSettle();
      expect(find.text('Beagle'), findsOneWidget);
      expect(find.text('Friendly and playful.'), findsOneWidget);
      expect(find.byType(Hero), findsWidgets);

      // Back navigation preserves the updated in-memory List.
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('6 companions'), findsOneWidget);
      expect(find.text('Milo'), findsOneWidget);
    },
  );

  testWidgets(
    'Back from Add Pet returns to My Pets without changing the collection',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const MyPetsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('5 companions'), findsOneWidget);
      expect(find.text('My Pets'), findsOneWidget);
    },
  );

  testWidgets(
    'Add Pet form validates required fields and age range',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AddPetScreen()),
      );
      await tester.pumpAndSettle();

      final addPetButton = find.widgetWithText(ElevatedButton, 'Add Pet');
      await tester.ensureVisible(addPetButton);
      await tester.pumpAndSettle();
      await tester.tap(addPetButton);
      await tester.pumpAndSettle();

      final savePetButton = find.widgetWithText(ElevatedButton, 'Save Pet');
      await tester.ensureVisible(savePetButton);
      await tester.pumpAndSettle();
      await tester.tap(savePetButton);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your pet name.'), findsOneWidget);
      expect(find.text('Please enter the breed.'), findsOneWidget);
      expect(find.text('Enter a whole number.'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Milo');
      await tester.enterText(fields.at(1), 'Beagle');
      await tester.enterText(fields.at(2), '31');

      await tester.ensureVisible(savePetButton);
      await tester.pumpAndSettle();
      await tester.tap(savePetButton);
      await tester.pumpAndSettle();

      expect(find.text('Age must be between 0 and 30.'), findsOneWidget);
    },
  );
}
