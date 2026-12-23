import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';

import '../data/registered_doctor.dart';
import 'doctor_photo_service.dart';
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

  /// The signed-in doctor's own directory document (photo included),
  /// or null when signed out / not registered as a doctor. Used by the
  /// profile form + own-profile header so an uploaded photo shows
  /// immediately, even before admin verification.
  static Stream<RegisteredDoctor?> watchOwn() {
    final uid = FirebaseAuthService.uid;
    if (!_available || uid == null) return Stream.value(null);
    return FirebaseFirestore.instance
        .collection('doctors')
        .doc(uid)
        .snapshots()
        .map(
          (doc) => doc.exists && doc.data() != null
              ? RegisteredDoctor.fromMap(doc.id, doc.data()!)
              : null,
        );
  }

  static void _requireOwnPhoto(String doctorId) {
    if (!DoctorPhotoService.canEditPhoto(
      currentUid: FirebaseAuthService.uid,
      doctorId: doctorId,
    )) {
      throw StateError(
        'Only the signed-in doctor can change their own profile photo.',
      );
    }
    if (Firebase.apps.isEmpty) {
      throw StateError('Firebase is not available right now.');
    }
  }

  /// Upload/replace the signed-in doctor's own profile photo.
  /// [sourceBytes] is compressed on-device (DoctorPhotoService) and
  /// stored as capped base64 on `doctors/{uid}` — zero-paid, no
  /// Firebase Storage. Ownership is checked here and again by the
  /// Firestore rule (`isSelf(doctorId)` + size cap); `verified` is
  /// never touched, so uploading a photo cannot self-verify.
  /// Returns the stored base64 string.
  static Future<String> saveOwnPhoto({
    required String doctorId,
    required Uint8List sourceBytes,
  }) async {
    _requireOwnPhoto(doctorId);
    final encoded = DoctorPhotoService.encodeForFirestore(sourceBytes);
    await FirebaseFirestore.instance.collection('doctors').doc(doctorId).set({
      'photoBase64': encoded,
      'photoUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return encoded;
  }

  /// Remove the signed-in doctor's own profile photo (falls back to
  /// the illustrative avatar everywhere).
  static Future<void> removeOwnPhoto({required String doctorId}) async {
    _requireOwnPhoto(doctorId);
    await FirebaseFirestore.instance.collection('doctors').doc(doctorId).set({
      'photoBase64': FieldValue.delete(),
      'photoUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
