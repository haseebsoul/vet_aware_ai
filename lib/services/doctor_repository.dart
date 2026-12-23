import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/registered_doctor.dart';
import 'firebase_auth_service.dart';

/// Bookable VetAware doctors from the Firestore `doctors` collection.
///
/// Only admin-verified doctors are bookable: unverified registrations
/// are filtered out here (query + client-side re-check) and are also
/// rejected by the Firestore appointment-create rule, so an unverified
/// doctor can never receive a booking request. The signed-in user is
/// likewise excluded — nobody can book themselves. Rules allow
/// signed-in reads only, so guests get an empty list and the UI
/// explains that sign-in is needed to see/book registered doctors.
class DoctorRepository {
  DoctorRepository._();

  static bool get _available {
    try {
      return Firebase.apps.isNotEmpty && FirebaseAuthService.isSignedIn;
    } catch (_) {
      return false;
    }
  }

  /// Pure bookability filter, kept separate for unit tests: verified
  /// doctors only, never the current user, sorted by name.
  static List<RegisteredDoctor> bookableDoctors(
    Iterable<RegisteredDoctor> doctors, {
    String? currentUid,
  }) {
    return doctors.where((d) => d.verified && d.id != currentUid).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  static Stream<List<RegisteredDoctor>> watchRegistered() {
    if (!_available) return Stream.value(const []);
    return FirebaseFirestore.instance
        .collection('doctors')
        .where('verified', isEqualTo: true)
        .snapshots()
        .map(
          (snap) => bookableDoctors(
            snap.docs.map((d) => RegisteredDoctor.fromMap(d.id, d.data())),
            currentUid: FirebaseAuthService.uid,
          ),
        );
  }

  static Future<List<RegisteredDoctor>> fetchRegistered() async {
    if (!_available) return const [];
    final snap = await FirebaseFirestore.instance
        .collection('doctors')
        .where('verified', isEqualTo: true)
        .get();
    return bookableDoctors(
      snap.docs.map((d) => RegisteredDoctor.fromMap(d.id, d.data())),
      currentUid: FirebaseAuthService.uid,
    );
  }
}
