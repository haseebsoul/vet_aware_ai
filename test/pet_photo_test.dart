import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/services/pet_image_service.dart';

void main() {
  test('Pet mapping persists and restores selected photo bytes', () {
    final photoBytes = Uint8List.fromList([10, 20, 30, 40, 50, 60]);
    final pet = Pet(
      id: 'photo-test',
      name: 'Milo',
      breed: 'Beagle',
      age: 4,
      imagePath: 'assets/images/pet_care_hero.png',
      vaccinationStatus: VaccinationStatus.notVaccinated,
      imageBytes: photoBytes,
    );

    final stored = pet.toMap();
    expect(stored['imageBase64'], base64Encode(photoBytes));

    final restored = Pet.fromMap(stored, id: 'photo-test');
    expect(restored.imageBytes, orderedEquals(photoBytes));
    expect(restored.name, 'Milo');
  });

  test('Photo compression returns a decodable JPEG within Firestore limit', () {
    final sourceImage = img.Image(width: 64, height: 64);
    img.fill(sourceImage, color: img.ColorRgb8(245, 120, 90));
    final sourceBytes = Uint8List.fromList(img.encodePng(sourceImage));

    final compressed = PetImageService.compressForFirestore(sourceBytes);

    expect(
      compressed.length,
      lessThanOrEqualTo(PetImageService.maxEncodedBytes),
    );
    expect(img.decodeImage(compressed), isNotNull);
  });
}
