import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/registered_doctor.dart';
import 'firebase_auth_service.dart';

/// Registered VetAware doctors from the Firestore `doctors` collection.
/// Rules allow signed-in reads only, so guests get an empty list and the
/// UI explains that sign-in is needed to see/book registered doctors.
class DoctorRepository {
  DoctorRepository._();

  static bool get _available {
    try {
      return Firebase.apps.isNotEmpty && FirebaseAuthService.isSignedIn;
    } catch (_) {
      return false;
    }
  }

  static Stream<List<RegisteredDoctor>> watchRegistered() {
    if (!_available) return Stream.value(const []);
    return FirebaseFirestore.instance
        .collection('doctors')
        .snapshots()
        .map(
          (snap) =>
              snap.docs
                  .map((d) => RegisteredDoctor.fromMap(d.id, d.data()))
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name)),
        );
  }

  static Future<List<RegisteredDoctor>> fetchRegistered() async {
    if (!_available) return const [];
    final snap = await FirebaseFirestore.instance.collection('doctors').get();
    return snap.docs
        .map((d) => RegisteredDoctor.fromMap(d.id, d.data()))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }
}
