import 'dart:typed_data';

import '../services/doctor_photo_service.dart';

/// A doctor who has registered on VetAware (`doctors/{uid}` in
/// Firestore). This is the only kind of doctor who can receive booking
/// requests, messages or shared reports in-app. Public directory
/// profiles (see doctor_directory.dart) are unclaimed and cannot.
class RegisteredDoctor {
  /// Firebase Auth uid — also the Firestore document id.
  final String id;
  final String name;
  final String specialization;
  final String clinic;
  final String city;
  final String fee;
  final String qualification;
  final String about;
  final String availability;

  /// Admin-controlled verification flag on the Firestore document.
  final bool verified;

  /// The doctor's own uploaded profile photo, stored as compressed
  /// base64 in Firestore (`photoBase64`, capped by DoctorPhotoService
  /// and firestore.rules) — the zero-paid pet-photo pattern, since
  /// Firebase Storage needs Blaze. Null when the doctor has not
  /// uploaded one; the UI then shows an illustrative avatar, never a
  /// stock/fake photo.
  final String? photoBase64;

  const RegisteredDoctor({
    required this.id,
    required this.name,
    this.specialization = '',
    this.clinic = '',
    this.city = '',
    this.fee = '',
    this.qualification = '',
    this.about = '',
    this.availability = '',
    this.verified = false,
    this.photoBase64,
  });

  factory RegisteredDoctor.fromMap(String id, Map<String, dynamic> data) {
    String s(String key) => '${data[key] ?? ''}'.trim();
    final availability = data['availability'];
    return RegisteredDoctor(
      id: id,
      name: s('name').isEmpty ? 'VetAware doctor' : s('name'),
      specialization: s('specialization'),
      clinic: s('clinic'),
      city: s('city'),
      fee: s('fee'),
      qualification: s('qualification'),
      about: s('bio').isNotEmpty ? s('bio') : s('about'),
      availability: availability is Map
          ? '${availability['summary'] ?? ''}'.trim()
          : s('availability'),
      verified: data['verified'] == true,
      photoBase64:
          DoctorPhotoService.isWithinLimit(
            data['photoBase64'] is String
                ? data['photoBase64'] as String
                : null,
          )
          ? data['photoBase64'] as String
          : null,
    );
  }

  String get initials {
    final parts = name
        .replaceFirst(RegExp(r'^Dr\.?\s+'), '')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Decoded photo bytes, or null when absent/corrupt/oversized.
  Uint8List? get photoBytes => DoctorPhotoService.tryDecode(photoBase64);

  bool get hasPhoto => photoBytes != null;

  RegisteredDoctor copyWith({String? photoBase64, bool clearPhoto = false}) =>
      RegisteredDoctor(
        id: id,
        name: name,
        specialization: specialization,
        clinic: clinic,
        city: city,
        fee: fee,
        qualification: qualification,
        about: about,
        availability: availability,
        verified: verified,
        photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
      );

  String get statusLabel =>
      verified ? 'Registered on VetAware · Verified' : 'Registered on VetAware';
}
