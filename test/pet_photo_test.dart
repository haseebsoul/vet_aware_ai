import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';

void main() {
  test('Pet mapping persists and restores selected photo bytes', () {
    final photoBytes = Uint8List.fromList([10, 20, 30, 40, 50, 60]);
    final pet = Pet(
      id: 'photo-test',
      name: 'Milo',
      breed: 'Beagle',
      age: 4,
      imagePath: 'assets/images/pet_care_hero.png',
      isVaccinated: false,
      imageBytes: photoBytes,
    );

    final stored = pet.toMap();
    expect(stored['imageBase64'], base64Encode(photoBytes));

    final restored = Pet.fromMap(stored, id: 'photo-test');
    expect(restored.imageBytes, orderedEquals(photoBytes));
    expect(restored.name, 'Milo');
  });
}
