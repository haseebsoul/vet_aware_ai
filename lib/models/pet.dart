import 'dart:convert';
import 'dart:typed_data';

// Pet is the app's main entity. The document ID is supplied by Firestore.
class Pet {
  final String? id;
  final String name;
  final String breed;
  final int age;
  final String imagePath;
  final bool isVaccinated;
  final bool isFavorite;
  final String notes;
  final Uint8List? imageBytes;

  const Pet({
    this.id,
    required this.name,
    required this.breed,
    required this.age,
    required this.imagePath,
    required this.isVaccinated,
    this.isFavorite = false,
    this.notes = '',
    this.imageBytes,
  });

  // Convert the entity into Firestore-safe primitive values.
  // Photos are compressed first, then stored as a Base64 string.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'nameLower': name.trim().toLowerCase(),
      'breed': breed,
      'breedLower': breed.trim().toLowerCase(),
      'age': age,
      'imagePath': imagePath,
      'imageBase64':
          imageBytes == null ? null : base64Encode(imageBytes!),
      'isVaccinated': isVaccinated,
      'isFavorite': isFavorite,
      'notes': notes,
    };
  }

  // Restore a Pet from a Firestore document.
  factory Pet.fromMap(Map<String, dynamic> map, {String? id}) {
    final encodedImage = map['imageBase64'];
    return Pet(
      id: id ?? map['id'] as String?,
      name: map['name'] as String? ?? '',
      breed: map['breed'] as String? ?? '',
      age: (map['age'] as num?)?.toInt() ?? 0,
      imagePath: map['imagePath'] as String? ?? '',
      isVaccinated: map['isVaccinated'] as bool? ?? false,
      isFavorite: map['isFavorite'] as bool? ?? false,
      notes: map['notes'] as String? ?? '',
      imageBytes: encodedImage is String && encodedImage.isNotEmpty
          ? base64Decode(encodedImage)
          : null,
    );
  }

  Pet copyWith({
    String? id,
    String? name,
    String? breed,
    int? age,
    String? imagePath,
    bool? isVaccinated,
    bool? isFavorite,
    String? notes,
    Uint8List? imageBytes,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      breed: breed ?? this.breed,
      age: age ?? this.age,
      imagePath: imagePath ?? this.imagePath,
      isVaccinated: isVaccinated ?? this.isVaccinated,
      isFavorite: isFavorite ?? this.isFavorite,
      notes: notes ?? this.notes,
      imageBytes: imageBytes ?? this.imageBytes,
    );
  }
}
