import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String uid;
  final String displayName;
  final String email;
  final String phone;
  final String city;
  final String area;

  const UserProfile({required this.uid, required this.displayName, required this.email, this.phone = '', this.city = '', this.area = ''});

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) => UserProfile(
        uid: uid,
        displayName: data['displayName'] as String? ?? '',
        email: data['email'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        city: data['city'] as String? ?? '',
        area: data['area'] as String? ?? '',
      );

  Map<String, dynamic> editableFields() => {'displayName': displayName.trim(), 'phone': phone.trim(), 'city': city.trim(), 'area': area.trim()};
  Map<String, dynamic> initialFields() => {...editableFields(), 'email': email, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()};
}
