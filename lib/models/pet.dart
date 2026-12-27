import 'dart:convert';
import 'dart:typed_data';

enum VaccinationStatus { unknown, notVaccinated, vaccinated }

extension VaccinationStatusLabel on VaccinationStatus {
  String get label => switch (this) {
    VaccinationStatus.unknown => 'Unknown',
    VaccinationStatus.notVaccinated => 'Not vaccinated',
    VaccinationStatus.vaccinated => 'Vaccinated',
  };
  String get storageValue => name;
  static VaccinationStatus fromStorage(Object? value) =>
      VaccinationStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => VaccinationStatus.unknown,
      );
}

class VaccinationRecord {
  final String name;
  final DateTime? date;
  final DateTime? nextDue;
  final String clinic;
  final String notes;
  const VaccinationRecord({
    required this.name,
    this.date,
    this.nextDue,
    this.clinic = '',
    this.notes = '',
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'date': date?.toUtc().toIso8601String(),
    'nextDue': nextDue?.toUtc().toIso8601String(),
    'clinic': clinic,
    'notes': notes,
  };

  factory VaccinationRecord.fromMap(Map<String, dynamic> map) =>
      VaccinationRecord(
        name: map['name']?.toString() ?? 'Vaccination',
        date: parsePetDate(map['date']),
        nextDue: parsePetDate(map['nextDue']),
        clinic: map['clinic']?.toString() ?? '',
        notes: map['notes']?.toString() ?? '',
      );

  VaccinationRecord copyWith({
    String? name,
    DateTime? date,
    DateTime? nextDue,
    String? clinic,
    String? notes,
    bool clearDate = false,
    bool clearNextDue = false,
  }) => VaccinationRecord(
    name: name ?? this.name,
    date: clearDate ? null : (date ?? this.date),
    nextDue: clearNextDue ? null : (nextDue ?? this.nextDue),
    clinic: clinic ?? this.clinic,
    notes: notes ?? this.notes,
  );

  @override
  bool operator ==(Object other) =>
      other is VaccinationRecord &&
      other.name == name &&
      other.date == date &&
      other.nextDue == nextDue &&
      other.clinic == clinic &&
      other.notes == notes;
  @override
  int get hashCode => Object.hash(name, date, nextDue, clinic, notes);
}

DateTime? parsePetDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  try {
    final dynamic v = value;
    final result = v.toDate(); // Firestore Timestamp, no import needed
    if (result is DateTime) return result;
  } catch (_) {}
  return DateTime.tryParse(value.toString());
}

/// Pet entity. Legacy documents (name/breed/age/isVaccinated only)
/// migrate transparently in [Pet.fromMap].
class Pet {
  static const int currentSchemaVersion = 2;
  static const List<String> speciesOptions = [
    'Dog',
    'Cat',
    'Bird',
    'Rabbit',
    'Fish',
    'Reptile',
    'Other',
  ];
  static const List<String> genderOptions = ['Female', 'Male', 'Unknown'];

  final String? id;
  final String ownerId;
  final String name;
  final String species;
  final String breed;
  final int age;
  final DateTime? dateOfBirth;
  final String gender;
  final double? weightKg;
  final String imagePath;
  final Uint8List? imageBytes;
  final String notes;
  final bool isFavourite;
  final VaccinationStatus vaccinationStatus;
  final List<VaccinationRecord> vaccinationRecords;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int schemaVersion;

  const Pet({
    this.id,
    this.ownerId = '',
    required this.name,
    this.species = 'Dog',
    required this.breed,
    required this.age,
    this.dateOfBirth,
    this.gender = 'Unknown',
    this.weightKg,
    this.imagePath = '',
    this.imageBytes,
    this.notes = '',
    this.isFavourite = false,
    this.vaccinationStatus = VaccinationStatus.unknown,
    this.vaccinationRecords = const [],
    this.createdAt,
    this.updatedAt,
    this.schemaVersion = currentSchemaVersion,
  });

  /// Back-compat: true only when we actually know the pet is vaccinated.
  bool get isVaccinated =>
      vaccinationStatus == VaccinationStatus.vaccinated ||
      vaccinationRecords.isNotEmpty;

  /// Unique Hero tag — never derived from the (duplicable) name alone.
  String get heroTag => 'pet-image-${id ?? identityHashCode(this)}';

  DateTime? get nextVaccinationDue {
    final dues =
        vaccinationRecords.map((r) => r.nextDue).whereType<DateTime>().toList()
          ..sort();
    return dues.isEmpty ? null : dues.first;
  }

  Map<String, dynamic> toMap() => {
    'name': name.trim(),
    'nameLower': name.trim().toLowerCase(),
    'species': species,
    'breed': breed.trim(),
    'breedLower': breed.trim().toLowerCase(),
    'age': age,
    'dateOfBirth': dateOfBirth?.toUtc().toIso8601String(),
    'gender': gender,
    'weightKg': weightKg,
    'imagePath': imagePath,
    'imageBase64': imageBytes == null ? null : base64Encode(imageBytes!),
    'isVaccinated': isVaccinated,
    'vaccinationStatus': vaccinationStatus.storageValue,
    'vaccinationRecords': vaccinationRecords.map((r) => r.toMap()).toList(),
    'notes': notes,
    'isFavourite': isFavourite,
    'ownerId': ownerId,
    'ownerUid': ownerId, // legacy field kept for rules/back-compat
    'createdAt': createdAt?.toUtc().toIso8601String(),
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
    'schemaVersion': schemaVersion,
  };

  factory Pet.fromMap(Map<String, dynamic> map, {String? id}) {
    final encoded = map['imageBase64'];
    Uint8List? bytes;
    if (encoded is String && encoded.isNotEmpty) {
      try {
        bytes = base64Decode(encoded);
      } catch (_) {
        bytes = null; // corrupt photo must not break the whole record
      }
    }
    final records = <VaccinationRecord>[];
    final raw = map['vaccinationRecords'];
    if (raw is List) {
      for (final r in raw) {
        if (r is Map) {
          records.add(VaccinationRecord.fromMap(Map<String, dynamic>.from(r)));
        }
      }
    }
    // Migration: legacy bool -> explicit status; absent stays "unknown".
    var status = VaccinationStatusLabel.fromStorage(map['vaccinationStatus']);
    if (map['vaccinationStatus'] == null && map['isVaccinated'] is bool) {
      status = (map['isVaccinated'] as bool)
          ? VaccinationStatus.vaccinated
          : VaccinationStatus.notVaccinated;
    }
    if (records.isNotEmpty) status = VaccinationStatus.vaccinated;
    final dob = parsePetDate(map['dateOfBirth']);
    var age = (map['age'] as num?)?.toInt() ?? 0;
    if (map['age'] == null && dob != null) {
      final now = DateTime.now();
      age =
          now.year -
          dob.year -
          ((now.month < dob.month ||
                  (now.month == dob.month && now.day < dob.day))
              ? 1
              : 0);
      if (age < 0) age = 0;
    }
    return Pet(
      id: id ?? map['id']?.toString(),
      ownerId: (map['ownerId'] ?? map['ownerUid'] ?? '').toString(),
      name: map['name']?.toString() ?? '',
      species: map['species']?.toString() ?? 'Dog',
      breed: map['breed']?.toString() ?? '',
      age: age,
      dateOfBirth: dob,
      gender: map['gender']?.toString() ?? 'Unknown',
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      imagePath: map['imagePath']?.toString() ?? '',
      imageBytes: bytes,
      notes: map['notes']?.toString() ?? '',
      isFavourite: map['isFavourite'] as bool? ?? false,
      vaccinationStatus: status,
      vaccinationRecords: records,
      createdAt: parsePetDate(map['createdAt']),
      updatedAt: parsePetDate(map['updatedAt']),
      schemaVersion:
          (map['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
    );
  }

  Pet copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? species,
    String? breed,
    int? age,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? gender,
    double? weightKg,
    bool clearWeight = false,
    String? imagePath,
    Uint8List? imageBytes,
    bool clearImageBytes = false,
    String? notes,
    bool? isFavourite,
    VaccinationStatus? vaccinationStatus,
    List<VaccinationRecord>? vaccinationRecords,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? schemaVersion,
    bool? isVaccinated,
  }) {
    var status = vaccinationStatus ?? this.vaccinationStatus;
    if (isVaccinated != null) {
      status = isVaccinated
          ? VaccinationStatus.vaccinated
          : VaccinationStatus.notVaccinated;
    }
    return Pet(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      age: age ?? this.age,
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      gender: gender ?? this.gender,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      imagePath: imagePath ?? this.imagePath,
      imageBytes: clearImageBytes ? null : (imageBytes ?? this.imageBytes),
      notes: notes ?? this.notes,
      isFavourite: isFavourite ?? this.isFavourite,
      vaccinationStatus: status,
      vaccinationRecords: vaccinationRecords ?? this.vaccinationRecords,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      schemaVersion: schemaVersion ?? this.schemaVersion,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Pet &&
      other.id == id &&
      other.ownerId == ownerId &&
      other.name == name &&
      other.species == species &&
      other.breed == breed &&
      other.age == age &&
      other.dateOfBirth == dateOfBirth &&
      other.gender == gender &&
      other.weightKg == weightKg &&
      other.imagePath == imagePath &&
      other.notes == notes &&
      other.isFavourite == isFavourite &&
      other.vaccinationStatus == vaccinationStatus &&
      other.schemaVersion == schemaVersion &&
      _eq(other.vaccinationRecords, vaccinationRecords) &&
      _bytesEq(other.imageBytes, imageBytes);

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    name,
    species,
    breed,
    age,
    dateOfBirth,
    gender,
    weightKg,
    imagePath,
    notes,
    isFavourite,
    vaccinationStatus,
    schemaVersion,
    Object.hashAll(vaccinationRecords),
    imageBytes == null ? null : Object.hashAll(imageBytes!),
  );

  static bool _eq(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _bytesEq(Uint8List? a, Uint8List? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
