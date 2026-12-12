import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/data/dummy_pets.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/my_pets_screen.dart';
import 'package:vet_aware_ai/screens/pet_detail_screen.dart';

void main() {
  final selectedBytes = Uint8List.fromList(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/pZ8AAAAASUVORK5CYII=',
    ),
  );

  setUp(() {
    petCollection
      ..clear()
      ..addAll(dummyPets);
  });

  testWidgets('Add Pet exposes a clearly labelled computer photo button',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MyPetsScreen(
          pickImageBytes: () async => selectedBytes,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    final addPetButton = find.widgetWithText(ElevatedButton, 'Add Pet');
    await tester.ensureVisible(addPetButton);
    await tester.pumpAndSettle();
    await tester.tap(addPetButton);
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(OutlinedButton, 'Choose photo from computer'),
      findsOneWidget,
    );
  });

  testWidgets('selected photo bytes preview and flow into PetCard and profile',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MyPetsScreen(
          pickImageBytes: () async => selectedBytes,
        ),
        routes: {
          '/pet-profile': (context) {
            final pet = ModalRoute.of(context)!.settings.arguments as Pet;
            return PetProfileScreen(pet: pet);
          },
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    final addPetButton = find.widgetWithText(ElevatedButton, 'Add Pet');
    await tester.ensureVisible(addPetButton);
    await tester.pumpAndSettle();
    await tester.tap(addPetButton);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Choose photo from computer'));
    await tester.pumpAndSettle();

    expect(find.text('Photo selected — tap to change'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Milo');
    await tester.enterText(fields.at(1), 'Beagle');
    await tester.enterText(fields.at(2), '4');
    await tester.enterText(fields.at(3), 'Friendly and playful.');

    final saveButton = find.widgetWithText(ElevatedButton, 'Save Pet');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Milo was added to your pets.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Milo'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final listImages = tester.widgetList<Image>(find.byType(Image));
    expect(listImages.any((image) => image.image is MemoryImage), isTrue);

    await tester.tap(find.text('Milo'));
    await tester.pumpAndSettle();

    final profileImages = tester.widgetList<Image>(find.byType(Image));
    expect(profileImages.any((image) => image.image is MemoryImage), isTrue);
  });
}
