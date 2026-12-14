import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/add_pet_screen.dart';

void main() {
  testWidgets('Add Pet validates required fields and the age range',
      (tester) async {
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

  testWidgets('Add Pet returns the completed pet to the calling screen',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _PetFormHarness()));

    await tester.tap(find.text('Open add form'));
    await tester.pumpAndSettle();

    // The AddPetScreen page opens first; tap its button to reveal the form sheet.
    final showAddForm = find.widgetWithText(ElevatedButton, 'Add Pet');
    await tester.ensureVisible(showAddForm);
    await tester.tap(showAddForm);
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

  testWidgets('Edit Pet opens with the existing pet values prefilled',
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
      const MaterialApp(
        home: _PetFormHarness(initialPet: existing),
      ),
    );

    await tester.tap(find.text('Open edit form'));
    await tester.pumpAndSettle();

    // The Edit Pet page opens first; tap its Add Pet action to reveal the edit sheet.
    final showEditForm = find.widgetWithText(ElevatedButton, 'Add Pet');
    await tester.ensureVisible(showEditForm);
    await tester.tap(showEditForm);
    await tester.pumpAndSettle();

    expect(find.text('Edit Pet'), findsNWidgets(2));
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text("Update your pet's details."), findsOneWidget);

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

class _PetFormHarness extends StatefulWidget {
  final Pet? initialPet;

  const _PetFormHarness({this.initialPet});

  @override
  State<_PetFormHarness> createState() => _PetFormHarnessState();
}

class _PetFormHarnessState extends State<_PetFormHarness> {
  Pet? _result;

  Future<void> _openForm() async {
    final pet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (context) => AddPetScreen(initialPet: widget.initialPet),
      ),
    );
    if (mounted && pet != null) {
      setState(() => _result = pet);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = _result;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: _openForm,
              child: Text(
                widget.initialPet == null ? 'Open add form' : 'Open edit form',
              ),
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
}
