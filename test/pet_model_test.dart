import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';

void main() {
  group('Pet Firestore mapping', () {
    test('round-trips all fields including vaccination records', () {
      final original = Pet(
        id: 'pet-1',
        ownerId: 'user-1',
        name: 'Milo',
        species: 'Cat',
        breed: 'Persian',
        age: 3,
        dateOfBirth: DateTime.utc(2023, 5, 1),
        gender: 'Male',
        weightKg: 4.5,
        imagePath: 'assets/images/luna_cat.jpg',
        notes: 'Likes quiet rooms',
        isFavourite: true,
        vaccinationStatus: VaccinationStatus.vaccinated,
        vaccinationRecords: [
          VaccinationRecord(
            name: 'Rabies',
            date: DateTime.utc(2026, 1, 10),
            nextDue: DateTime.utc(2027, 1, 10),
            clinic: 'City Vet',
            notes: 'No reaction',
          ),
        ],
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 2, 1),
      ).copyWith(imageBytes: Uint8List.fromList([1, 2, 3]));

      final restored = Pet.fromMap(original.toMap(), id: 'pet-1');
      expect(restored, original);
      expect(restored.isVaccinated, isTrue);
      expect(restored.nextVaccinationDue, DateTime.utc(2027, 1, 10));
      expect(original.toMap()['ownerUid'], 'user-1');
      expect(original.toMap()['schemaVersion'], Pet.currentSchemaVersion);
    });

    test('legacy document migrates isVaccinated and defaults honestly', () {
      final legacy = Pet.fromMap({
        'name': 'Bella',
        'breed': 'Labrador',
        'age': 2,
        'isVaccinated': true,
      }, id: 'bella');
      expect(legacy.vaccinationStatus, VaccinationStatus.vaccinated);
      expect(legacy.species, 'Dog');
      expect(legacy.gender, 'Unknown');
      expect(legacy.weightKg, isNull);

      final unknown = Pet.fromMap({'name': 'Bella', 'breed': 'Lab', 'age': 2});
      expect(unknown.vaccinationStatus, VaccinationStatus.unknown);
      expect(unknown.isVaccinated, isFalse);
    });

    test('fromMap tolerates absent/corrupt optional values', () {
      final pet = Pet.fromMap({
        'name': 'Bella',
        'breed': 'Labrador',
        'age': 2,
        'imageBase64': '!!!not-base64!!!',
      }, id: 'bella-id');
      expect(pet.imageBytes, isNull);
      expect(pet.notes, isEmpty);
    });

    test('copyWith isVaccinated compat and clear flags', () {
      const pet = Pet(name: 'A', breed: 'B', age: 1, weightKg: 3);
      expect(
        pet.copyWith(isVaccinated: true).vaccinationStatus,
        VaccinationStatus.vaccinated,
      );
      expect(pet.copyWith(clearWeight: true).weightKg, isNull);
      expect(pet.copyWith(name: 'C').name, 'C');
    });

    test('hero tags differ for duplicate names with different ids', () {
      const a = Pet(id: '1', name: 'Milo', breed: 'Beagle', age: 2);
      const b = Pet(id: '2', name: 'Milo', breed: 'Beagle', age: 2);
      expect(a.heroTag, isNot(b.heroTag));
    });
  });
}
