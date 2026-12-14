import 'firestore_value.dart';

class Veterinarian {
  final String id;
  final String ownerUid;
  final String displayName;
  final String clinicName;
  final String bio;
  final String qualifications;
  final int experienceYears;
  final List<String> specialties;
  final List<String> services;
  final List<String> speciesAccepted;
  final String city;
  final String area;
  final String address;
  final String phone;
  final String email;
  final Map<String, String> openingHours;
  final num? consultationFee;
  final String currencyCode;
  final bool isVerified;
  final bool isActive;

  const Veterinarian({required this.id, required this.ownerUid, required this.displayName, this.clinicName = '', this.bio = '', this.qualifications = '', this.experienceYears = 0, this.specialties = const [], this.services = const [], this.speciesAccepted = const [], this.city = '', this.area = '', this.address = '', this.phone = '', this.email = '', this.openingHours = const {}, this.consultationFee, this.currencyCode = '', this.isVerified = false, this.isActive = false});

  factory Veterinarian.fromMap(String id, Map<String, dynamic> data) => Veterinarian(
        id: id, ownerUid: data['ownerUid'] as String? ?? '', displayName: data['displayName'] as String? ?? '',
        clinicName: data['clinicName'] as String? ?? '', bio: data['bio'] as String? ?? '', qualifications: data['qualifications'] as String? ?? '',
        experienceYears: (data['experienceYears'] as num?)?.toInt() ?? 0, specialties: stringList(data['specialties']),
        services: stringList(data['services']), speciesAccepted: stringList(data['speciesAccepted']), city: data['city'] as String? ?? '',
        area: data['area'] as String? ?? '', address: data['address'] as String? ?? '', phone: data['phone'] as String? ?? '',
        email: data['email'] as String? ?? '', openingHours: (data['openingHours'] as Map?)?.map((k, v) => MapEntry(k.toString(), v.toString())) ?? const {}, consultationFee: data['consultationFee'] as num?, currencyCode: data['currencyCode'] as String? ?? '',
        isVerified: data['isVerified'] == true, isActive: data['isActive'] == true,
      );
}
