import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/add_pet_screen.dart';
import 'package:vet_aware_ai/widgets/app_text_field.dart';

void main() {
  testWidgets('Add Pet validates required fields and age range', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddPetScreen()));
    final save = find.widgetWithText(ElevatedButton, 'Save Pet');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Please enter your pet name.'), findsOneWidget);
    expect(find.text('Please enter the breed.'), findsOneWidget);
    expect(find.text('Enter a whole number.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('pet-name')), 'Milo');
    await tester.enterText(find.byKey(const Key('pet-breed')), 'Beagle');
    await tester.enterText(find.byKey(const Key('pet-age')), '31');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Age must be between 0 and 30.'), findsOneWidget);
  });

  testWidgets('Add Pet returns completed pet with new fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Harness()));
    await tester.tap(find.text('Open add form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pet-name')), 'Milo');
    await tester.enterText(find.byKey(const Key('pet-breed')), 'Beagle');
    await tester.enterText(find.byKey(const Key('pet-age')), '4');
    await tester.enterText(find.byKey(const Key('pet-weight')), '9.5');
    await tester.enterText(
      find.byKey(const Key('pet-notes')),
      'Friendly and playful.',
    );
    final save = find.widgetWithText(ElevatedButton, 'Save Pet');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Milo'), findsOneWidget);
    expect(find.text('Weight: 9.5'), findsOneWidget);
    expect(find.text('Species: Dog'), findsOneWidget);
  });

  testWidgets('Edit Pet prefills existing values', (tester) async {
    const existing = Pet(
      id: 'stored-pet-id',
      name: 'Luna',
      species: 'Cat',
      breed: 'Persian Cat',
      age: 2,
      gender: 'Female',
      weightKg: 3.2,
      imagePath: 'assets/images/luna_cat.jpg',
      vaccinationStatus: VaccinationStatus.vaccinated,
      notes: 'Prefers quiet places.',
    );
    await tester.pumpWidget(
      const MaterialApp(home: _Harness(initialPet: existing)),
    );
    await tester.tap(find.text('Open edit form'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Pet'), findsOneWidget);
    expect(find.text("Update your pet's details."), findsOneWidget);
    final save = find.widgetWithText(ElevatedButton, 'Save Changes');
    await tester.ensureVisible(save);
    expect(save, findsOneWidget);
    expect(
      tester
          .widget<AppTextField>(find.byKey(const Key('pet-name')))
          .controller
          ?.text,
      'Luna',
    );
    expect(
      tester
          .widget<AppTextField>(find.byKey(const Key('pet-age')))
          .controller
          ?.text,
      '2',
    );
  });
}

class _Harness extends StatefulWidget {
  final Pet? initialPet;
  const _Harness({this.initialPet});
  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  Pet? _result;
  Future<void> _open() async {
    final pet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (_) => AddPetScreen(initialPet: widget.initialPet),
      ),
    );
    if (mounted && pet != null) setState(() => _result = pet);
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
              onPressed: _open,
              child: Text(
                widget.initialPet == null ? 'Open add form' : 'Open edit form',
              ),
            ),
            if (pet != null) ...[
              Text(pet.name),
              Text('Weight: ${pet.weightKg}'),
              Text('Species: ${pet.species}'),
            ],
          ],
        ),
      ),
    );
  }
}
