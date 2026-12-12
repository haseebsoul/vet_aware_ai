import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/add_pet_screen.dart';
import 'package:vet_aware_ai/screens/my_pets_screen.dart';
import 'package:vet_aware_ai/screens/pet_detail_screen.dart';

void main() {
  testWidgets(
    'Add Pet returns a Pet, updates the list, and opens its detail screen',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const MyPetsScreen(),
          routes: {
            '/add-pet': (context) => const AddPetScreen(),
            '/pet-profile': (context) {
              final pet =
                  ModalRoute.of(context)!.settings.arguments as Pet;
              return PetProfileScreen(pet: pet);
            },
          },
        ),
      );
      await tester.pumpAndSettle();

      // The five starter pets are shown first.
      expect(find.text('5 companions'), findsOneWidget);

      // Open Add Pet, then open the form sheet.
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Pet'));
      await tester.pumpAndSettle();

      // Complete all required fields and optional notes.
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));
      await tester.enterText(fields.at(0), 'Milo');
      await tester.enterText(fields.at(1), 'Beagle');
      await tester.enterText(fields.at(2), '4');
      await tester.enterText(fields.at(3), 'Friendly and playful.');

      await tester.ensureVisible(find.text('Save Pet'));
      await tester.tap(find.text('Save Pet'));
      await tester.pumpAndSettle();

      // The returned Pet is added to the in-memory list.
      expect(find.text('6 companions'), findsOneWidget);
      expect(find.text('Milo'), findsOneWidget);
      expect(find.text('Milo was added to your pets.'), findsOneWidget);

      // Tapping the new card sends that Pet to the detail screen.
      await tester.tap(find.text('Milo'));
      await tester.pumpAndSettle();
      expect(find.text('Beagle'), findsOneWidget);
      expect(find.text('Friendly and playful.'), findsOneWidget);
      expect(find.byType(Hero), findsWidgets);

      // Back navigation returns to the updated list.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('6 companions'), findsOneWidget);
    },
  );

  testWidgets('Add Pet form validates required fields and age range',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: const AddPetScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Pet'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Pet'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your pet name.'), findsOneWidget);
    expect(find.text('Please enter the breed.'), findsOneWidget);
    expect(find.text('Enter a whole number.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Milo');
    await tester.enterText(fields.at(1), 'Beagle');
    await tester.enterText(fields.at(2), '31');
    await tester.tap(find.text('Save Pet'));
    await tester.pumpAndSettle();
    expect(find.text('Age must be between 0 and 30.'), findsOneWidget);
  });
}
