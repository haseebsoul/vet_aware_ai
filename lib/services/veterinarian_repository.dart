import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/availability_slot.dart';
import '../models/veterinarian.dart';
import '../models/veterinarian_application.dart';

class VeterinarianRepository {
  VeterinarianRepository._();
  static final instance = VeterinarianRepository._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Please sign in first.'));

  Stream<List<Veterinarian>> watchDirectory() => _db.collection('veterinarians').where('isVerified', isEqualTo: true).where('isActive', isEqualTo: true).limit(100).snapshots().map((s) => s.docs.map((d) => Veterinarian.fromMap(d.id, d.data())).toList()..sort((a, b) => a.displayName.compareTo(b.displayName)));
  Future<Veterinarian?> getById(String id) async {
    final doc = await _db.collection('veterinarians').doc(id).get();
    if (!doc.exists) return null;
    final vet = Veterinarian.fromMap(doc.id, doc.data()!);
    return vet.isVerified && vet.isActive ? vet : null;
  }
  Stream<Veterinarian?> watchMyProvider() => _db.collection('veterinarians').where('ownerUid', isEqualTo: _uid).snapshots().map((s) {
        for (final d in s.docs) {
          final vet = Veterinarian.fromMap(d.id, d.data());
          if (vet.ownerUid == _uid && vet.isVerified && vet.isActive) return vet;
        }
        return null;
      });
  Stream<VeterinarianApplication?> watchMyApplication() => _db.collection('veterinarianApplications').doc(_uid).snapshots().map((s) => s.exists ? VeterinarianApplication.fromMap(s.data()!) : null);
  Future<void> submitApplication(VeterinarianApplication application) async {
    if (application.displayName.trim().isEmpty || application.clinicName.trim().isEmpty || application.qualifications.trim().isEmpty || application.phone.trim().isEmpty || application.experienceYears < 0 || application.experienceYears > 80) throw ArgumentError('Complete the required professional and practice details.');
    final ref = _db.collection('veterinarianApplications').doc(_uid);
    await _db.runTransaction((tx) async {
      final old = await tx.get(ref);
      final oldStatus = old.data()?['applicationStatus'];
      if (old.exists && !{'pending', 'rejected'}.contains(oldStatus)) throw StateError('This application is already under review or approved.');
      final data = application.toMap(_uid);
      data['email'] = FirebaseAuth.instance.currentUser?.email ?? '';
      if (oldStatus == 'rejected') data['applicationStatus'] = 'pending';
      if (old.exists) {
        data.remove('submittedAt');
        tx.update(ref, data);
      } else {
        tx.set(ref, data);
      }
    });
  }

  Future<void> updateMyProvider({required String vetId, required String bio, required String phone, required String email, required List<String> services}) async {
    if (bio.length > 2000 || phone.length > 40 || email.length > 200 || services.length > 30 || services.any((s) => s.length > 60)) throw ArgumentError('Check the profile details and try again.');
    final ref = _db.collection('veterinarians').doc(vetId);
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      final data = snapshot.data();
      if (!snapshot.exists || data?['ownerUid'] != _uid || data?['isVerified'] != true || data?['isActive'] != true) throw StateError('Only the linked, approved provider can edit this profile.');
      tx.update(ref, {'bio': bio.trim(), 'phone': phone.trim(), 'email': email.trim(), 'services': services.map((e) => e.trim()).where((e) => e.isNotEmpty).toList(), 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
  CollectionReference<Map<String, dynamic>> _slots(String vetId) => _db.collection('veterinarians').doc(vetId).collection('availabilitySlots');
  Stream<List<AvailabilitySlot>> watchAvailableSlots(String vetId) => _slots(vetId).where('status', isEqualTo: 'available').snapshots().map((s) => s.docs.map((d) => AvailabilitySlot.fromMap(d.id, d.data())).where((slot) => slot.startAt.isAfter(DateTime.now())).toList()..sort((a, b) => a.startAt.compareTo(b.startAt)));
  Stream<List<AvailabilitySlot>> watchProviderSlots(String vetId) => _slots(vetId).snapshots().map((s) => s.docs.map((d) => AvailabilitySlot.fromMap(d.id, d.data())).toList()..sort((a, b) => a.startAt.compareTo(b.startAt)));

  // Fixed 30-minute slots with deterministic IDs make exact overlaps impossible.
  Future<void> addSlot(String vetId, DateTime startAt) async {
    if (startAt.minute % 30 != 0 || startAt.second != 0 || startAt.millisecond != 0) throw ArgumentError('Choose a start time on the hour or half-hour.');
    final now = DateTime.now();
    if (!startAt.isAfter(now) || startAt.isAfter(now.add(const Duration(days: 60)))) throw ArgumentError('Choose a future time within the next 60 days.');
    final vetRef = _db.collection('veterinarians').doc(vetId);
    final slotRef = _slots(vetId).doc(startAt.toUtc().millisecondsSinceEpoch.toString());
    await _db.runTransaction((tx) async {
      final vetSnap = await tx.get(vetRef);
      final slotSnap = await tx.get(slotRef);
      final vet = vetSnap.data();
      if (!vetSnap.exists || vet?['ownerUid'] != _uid || vet?['isVerified'] != true || vet?['isActive'] != true) throw StateError('This provider account is not approved to manage availability.');
      if (slotSnap.exists) throw StateError('That time is already on the schedule.');
      tx.set(slotRef, {'startAt': Timestamp.fromDate(startAt.toUtc()), 'endAt': Timestamp.fromDate(startAt.toUtc().add(const Duration(minutes: 30))), 'localOffsetMinutes': startAt.timeZoneOffset.inMinutes, 'status': 'available', 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
    });
  }

  Future<void> setSlotUnavailable(String vetId, AvailabilitySlot slot) async {
    if (slot.status != 'available') throw StateError('Only an unused available slot can be changed.');
    final vetRef = _db.collection('veterinarians').doc(vetId);
    final slotRef = _slots(vetId).doc(slot.id);
    await _db.runTransaction((tx) async {
      final vet = await tx.get(vetRef);
      final current = await tx.get(slotRef);
      if (vet.data()?['ownerUid'] != _uid || current.data()?['status'] != 'available') throw StateError('This slot can no longer be changed.');
      tx.update(slotRef, {'status': 'unavailable', 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
}
