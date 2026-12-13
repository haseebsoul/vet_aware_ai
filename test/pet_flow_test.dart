import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/add_pet_screen.dart';

void main() {
  testWidgets('Add Pet validates required fields and age range', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AddPetScreen()));

    final openForm = find.widgetWithText(ElevatedButton, 'Add Pet');
    await tester.ensureVisible(openForm);
    await tester.tap(openForm);
    await tester.pumpAndSettle();

    final saveButton = find.widgetWithText(ElevatedButton, 'Save Pet');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your pet name.'), findsOneWidget);
    expect(find.text('Please enter the breed.'), findsOneWidget);
    expect(find.text('Enter a whole number.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Milo');
    await tester.enterText(fields.at(1), 'Beagle');
    await tester.enterText(fields.at(2), '31');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Age must be between 0 and 30.'), findsOneWidget);
  });

  testWidgets('Add Pet returns a completed entity to its caller', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _AddPetHarness()));

    await tester.tap(find.text('Open add form'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Milo');
    await tester.enterText(fields.at(1), 'Beagle');
    await tester.enterText(fields.at(2), '4');
    await tester.enterText(fields.at(3), 'Friendly and playful.');

    final saveButton = find.widgetWithText(ElevatedButton, 'Save Pet');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Milo'), findsOneWidget);
    expect(find.text('Beagle'), findsOneWidget);
    expect(find.text('Age: 4'), findsOneWidget);
    expect(find.text('Notes: Friendly and playful.'), findsOneWidget);
  });
}

class _AddPetHarness extends StatefulWidget {
  const _AddPetHarness();

  @override
  State<_AddPetHarness> createState() => _AddPetHarnessState();
}

class _AddPetHarnessState extends State<_AddPetHarness> {
  Pet? _savedPet;

  Future<void> _openForm() async {
    final pet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (context) => const AddPetScreen(),
      ),
    );
    if (mounted && pet != null) setState(() => _savedPet = pet);
  }

  @override
  Widget build(BuildContext context) {
    final pet = _savedPet;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: _openForm,
              child: const Text('Open add form'),
            ),
            if (pet != null) ...[
              Text(pet.name),
              Text(pet.breed),
              Text('Age: ${pet.age}'),
              Text('Notes: ${pet.notes}'),
            ],
          ],
        ),
      ),
    );
  }

  testWidgets('Edit Pet pre-fills stored values and returns edit mode labels',
      (tester) async {
    const existing = Pet(
      id: 'stored-pet-id',
      name: 'Luna',
      breed: 'Persian Cat',
      age: 2,
      imagePath: 'assets/images/luna_cat.jpg',
      isVaccinated: true,
      notes: 'Prefers quiet places.',
    );

    await tester.pumpWidget(
      const MaterialApp(home: AddPetScreen(initialPet: existing)),
    );

    expect(find.text('Edit Pet'), findsOneWidget);
    final openForm = find.widgetWithText(ElevatedButton, 'Add Pet');
    await tester.ensureVisible(openForm);
    await tester.tap(openForm);
    await tester.pumpAndSettle();

    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text('Update your pet\\'s details.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(fields.at(0)).controller?.text, 'Luna');
    expect(
      tester.widget<TextFormField>(fields.at(1)).controller?.text,
      'Persian Cat',
    );
    expect(tester.widget<TextFormField>(fields.at(2)).controller?.text, '2');
    expect(
      tester.widget<TextFormField>(fields.at(3)).controller?.text,
      'Prefers quiet places.',
    );
  });

}
