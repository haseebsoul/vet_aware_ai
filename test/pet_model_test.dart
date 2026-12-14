import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';

void main() {
  group('Pet Firestore mapping', () {
    test('toMap and fromMap preserve pet fields and photo bytes', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      const original = Pet(
        id: 'pet-document-id',
        name: 'Milo',
        breed: 'Persian',
        age: 3,
        imagePath: 'assets/images/milo.jpg',
        isVaccinated: true,
        notes: 'Likes quiet rooms',
      );
      final petWithPhoto = original.copyWith(imageBytes: bytes);
      final restored = Pet.fromMap(
        petWithPhoto.toMap(),
        id: 'pet-document-id',
      );

      expect(restored.id, 'pet-document-id');
      expect(restored.name, 'Milo');
      expect(restored.breed, 'Persian');
      expect(restored.age, 3);
      expect(restored.isVaccinated, isTrue);
      expect(restored.notes, 'Likes quiet rooms');
      expect(restored.imageBytes, orderedEquals(bytes));
    });

    test('fromMap tolerates absent optional values', () {
      final pet = Pet.fromMap({
        'name': 'Bella',
        'breed': 'Labrador',
        'age': 2,
      }, id: 'bella-id');

      expect(pet.id, 'bella-id');
      expect(pet.imageBytes, isNull);
      expect(pet.isVaccinated, isFalse);
      expect(pet.notes, isEmpty);
    });
  });
}
