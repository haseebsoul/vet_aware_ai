import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  ProfileRepository._();
  static final instance = ProfileRepository._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  Future<void> ensureFor(User user) async {
    final doc = _doc(user.uid);
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(doc);
      if (!snapshot.exists) {
        tx.set(doc, UserProfile(uid: user.uid, displayName: user.displayName ?? '', email: user.email ?? '').initialFields());
      }
    });
  }

  Stream<UserProfile?> watchMine() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    return _doc(user.uid).snapshots().map((s) => s.exists ? UserProfile.fromMap(user.uid, s.data()!) : null);
  }

  Future<void> updateMine({required String displayName, required String phone, required String city, required String area}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    if (displayName.trim().isEmpty || displayName.trim().length > 100 || phone.trim().length > 40 || city.trim().length > 100 || area.trim().length > 100) {
      throw ArgumentError('Check the profile details and try again.');
    }
    await _doc(user.uid).set({...UserProfile(uid: user.uid, displayName: displayName, email: user.email ?? '', phone: phone, city: city, area: area).editableFields(), 'email': user.email ?? '', 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    await user.updateDisplayName(displayName.trim());
  }
}
