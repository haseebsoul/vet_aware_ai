import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_value.dart';

class VeterinarianApplication {
  final String displayName, email, phone, clinicName, qualifications, licenseNumber, city, area, address, status;
  final int experienceYears;
  final List<String> specialties, speciesAccepted;
  final DateTime? submittedAt;

  const VeterinarianApplication({required this.displayName, required this.email, required this.phone, required this.clinicName, required this.qualifications, this.licenseNumber = '', required this.experienceYears, this.specialties = const [], this.speciesAccepted = const [], this.city = '', this.area = '', this.address = '', this.status = 'pending', this.submittedAt});

  factory VeterinarianApplication.fromMap(Map<String, dynamic> data) => VeterinarianApplication(
        displayName: data['displayName'] as String? ?? '', email: data['email'] as String? ?? '', phone: data['phone'] as String? ?? '',
        clinicName: data['clinicName'] as String? ?? '', qualifications: data['qualifications'] as String? ?? '', licenseNumber: data['licenseNumber'] as String? ?? '',
        experienceYears: (data['experienceYears'] as num?)?.toInt() ?? 0, specialties: stringList(data['specialties']), speciesAccepted: stringList(data['speciesAccepted']),
        city: data['city'] as String? ?? '', area: data['area'] as String? ?? '', address: data['address'] as String? ?? '',
        status: data['applicationStatus'] as String? ?? 'pending', submittedAt: dateTimeFromFirestore(data['submittedAt']),
      );

  Map<String, dynamic> toMap(String uid) => {
        'applicantUid': uid, 'displayName': displayName.trim(), 'email': email.trim(), 'phone': phone.trim(),
        'clinicName': clinicName.trim(), 'qualifications': qualifications.trim(), 'licenseNumber': licenseNumber.trim(),
        'experienceYears': experienceYears, 'specialties': specialties, 'speciesAccepted': speciesAccepted,
        'city': city.trim(), 'area': area.trim(), 'address': address.trim(), 'applicationStatus': status,
        'submittedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
      };
}
