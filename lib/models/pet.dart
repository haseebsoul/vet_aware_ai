import 'dart:typed_data';

// Pet = the "form" every pet fills in. This is our main entity.
class Pet {
  // Pet details. "final" = set once, never changed.
  final String name;
  final String breed;
  final int age;
  final String imagePath;
  final bool isVaccinated;
  final String notes;

  // Optional bytes for a photo selected from the user's device.
  // Assignment 3 stores these only in memory; permanent storage comes later.
  final Uint8List? imageBytes;

  // Constructor = the order form. "required" = you must fill it in.
  const Pet({
    required this.name,
    required this.breed,
    required this.age,
    required this.imagePath,
    required this.isVaccinated,
    this.notes = '',
    this.imageBytes,
  });
}
