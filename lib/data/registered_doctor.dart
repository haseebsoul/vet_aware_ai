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

  String get statusLabel =>
      verified ? 'Registered on VetAware · Verified' : 'Registered on VetAware';
}
