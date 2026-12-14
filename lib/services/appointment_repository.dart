import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/appointment.dart';
import '../models/availability_slot.dart';
import '../models/pet.dart';
import '../models/veterinarian.dart';
import 'appointment_status_policy.dart';

class AppointmentRepository {
  AppointmentRepository._();
  static final instance = AppointmentRepository._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Please sign in first.'));

  Stream<List<Appointment>> watchMine() => _db.collection('appointments').where('ownerUid', isEqualTo: _uid).snapshots().map(_sortAppointments);
  Stream<List<Appointment>> watchProvider(String vetId) => _db.collection('appointments').where('vetId', isEqualTo: vetId).snapshots().map(_sortAppointments);
  List<Appointment> _sortAppointments(QuerySnapshot<Map<String, dynamic>> s) {
    final list = s.docs.map((d) => Appointment.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => a.startAt.compareTo(b.startAt));
    return list;
  }

  Future<String> requestAppointment({required Veterinarian vet, required Pet pet, required AvailabilitySlot slot, required String reason, required String notes}) async {
    if (pet.id == null || reason.trim().isEmpty || reason.trim().length > 300 || notes.length > 1500) throw ArgumentError('Choose a saved pet, enter a short reason, and keep optional notes under 1,500 characters.');
    final uid = _uid;
    final petRef = _db.collection('users').doc(uid).collection('pets').doc(pet.id);
    final vetRef = _db.collection('veterinarians').doc(vet.id);
    final slotRef = vetRef.collection('availabilitySlots').doc(slot.id);
    final appointmentRef = _db.collection('appointments').doc();
    final reminderRef = _db.collection('users').doc(uid).collection('reminders').doc('appointment_${appointmentRef.id}');
    await _db.runTransaction((tx) async {
      final petSnap = await tx.get(petRef);
      final vetSnap = await tx.get(vetRef);
      final slotSnap = await tx.get(slotRef);
      final currentSlot = slotSnap.data();
      if (!petSnap.exists) throw StateError('That pet is no longer available in your account.');
      if (vetSnap.data()?['isVerified'] != true || vetSnap.data()?['isActive'] != true) throw StateError('This provider is no longer accepting requests.');
      if (!slotSnap.exists || currentSlot?['status'] != 'available') throw StateError('That time was just booked. Please choose another available time.');
      final start = (currentSlot!['startAt'] as Timestamp).toDate();
      final end = (currentSlot['endAt'] as Timestamp).toDate();
      if (!start.isAfter(DateTime.now().toUtc())) throw StateError('That appointment time has passed. Refresh availability.');
      tx.set(appointmentRef, {
        'ownerUid': uid, 'petId': pet.id, 'petNameSnapshot': petSnap.data()?['name'] ?? pet.name,
        'vetId': vet.id, 'vetNameSnapshot': vetSnap.data()?['displayName'] ?? '', 'clinicNameSnapshot': vetSnap.data()?['clinicName'] ?? '',
        'slotId': slot.id, 'startAt': Timestamp.fromDate(start), 'endAt': Timestamp.fromDate(end),
        'reason': reason.trim(), 'ownerNotes': notes.trim(), 'status': 'requested',
        'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(slotRef, {'status': 'reserved', 'appointmentId': appointmentRef.id, 'reservedByUid': uid, 'updatedAt': FieldValue.serverTimestamp()});
      final dayBefore = start.subtract(const Duration(days: 1));
      final reminderAt = dayBefore.isAfter(DateTime.now().toUtc()) ? dayBefore : DateTime.now().toUtc();
      tx.set(reminderRef, {'ownerUid': uid, 'petId': pet.id, 'title': 'Appointment at ${vetSnap.data()?['clinicName'] ?? 'clinic'}', 'description': 'Appointment request submitted. Check the appointment status before travelling.', 'type': 'appointment', 'appointmentId': appointmentRef.id, 'dueAt': Timestamp.fromDate(reminderAt), 'status': 'pending', 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
    });
    return appointmentRef.id;
  }

  Future<void> cancelByOwner(Appointment appointment) async {
    final ref = _db.collection('appointments').doc(appointment.id);
    final slotRef = _db.collection('veterinarians').doc(appointment.vetId).collection('availabilitySlots').doc(appointment.slotId);
    await _db.runTransaction((tx) async {
      final appt = await tx.get(ref);
      final slot = await tx.get(slotRef);
      final reminderRef = _db.collection('users').doc(_uid).collection('reminders').doc('appointment_${appointment.id}');
      final reminder = await tx.get(reminderRef);
      if (!appt.exists || !slot.exists || slot.data()?['appointmentId'] != appointment.id) throw StateError('Appointment availability could not be verified. Refresh and try again.');
      final data = appt.data();
      if (data?['ownerUid'] != _uid || !AppointmentStatusPolicy.ownerCanCancel(data?['status'] as String? ?? '', (data?['startAt'] as Timestamp).toDate(), DateTime.now().toUtc())) throw StateError('This appointment can no longer be cancelled.');
      tx.update(ref, {'status': 'cancelled_by_owner', 'updatedAt': FieldValue.serverTimestamp()});
      if (slot.exists && slot.data()?['appointmentId'] == appointment.id) tx.update(slotRef, {'status': 'available', 'appointmentId': FieldValue.delete(), 'reservedByUid': FieldValue.delete(), 'updatedAt': FieldValue.serverTimestamp()});
      if (reminder.exists) tx.update(reminderRef, {'status': 'dismissed', 'updatedAt': FieldValue.serverTimestamp()});
    });
  }

  Future<void> respondAsProvider(Appointment appointment, {required String status, String response = ''}) async {
    if (!{'confirmed', 'rejected', 'completed', 'no_show', 'cancelled_by_vet'}.contains(status) || response.length > 500) throw ArgumentError('Invalid response.');
    final ref = _db.collection('appointments').doc(appointment.id);
    final vetRef = _db.collection('veterinarians').doc(appointment.vetId);
    final slotRef = vetRef.collection('availabilitySlots').doc(appointment.slotId);
    await _db.runTransaction((tx) async {
      final apptSnap = await tx.get(ref);
      final vetSnap = await tx.get(vetRef);
      final slotSnap = await tx.get(slotRef);
      if (!apptSnap.exists || !slotSnap.exists) throw StateError('Appointment availability could not be verified. Refresh and try again.');
      final data = apptSnap.data();
      final ownerUid = data?['ownerUid'] as String?;
      if (ownerUid == null) throw StateError('Appointment owner could not be verified.');
      final reminderRef = _db.collection('users').doc(ownerUid).collection('reminders').doc('appointment_${appointment.id}');
      final reminderSnap = await tx.get(reminderRef);
      if (vetSnap.data()?['ownerUid'] != _uid || vetSnap.data()?['isVerified'] != true || vetSnap.data()?['isActive'] != true) throw StateError('This provider account cannot manage the appointment.');
      final oldStatus = data?['status'] as String? ?? '';
      final expectedSlotStatus = oldStatus == 'requested' ? 'reserved' : 'booked';
      if (slotSnap.data()?['appointmentId'] != appointment.id || slotSnap.data()?['status'] != expectedSlotStatus) throw StateError('The linked time slot is out of sync. Contact support before changing this appointment.');
      final allowed = apptSnap.exists && AppointmentStatusPolicy.providerCanRespond(oldStatus, status, (data?['endAt'] as Timestamp).toDate(), DateTime.now().toUtc());
      if (!apptSnap.exists || data?['vetId'] != appointment.vetId || !allowed) throw StateError('This appointment status has changed or the requested action is not allowed.');
      tx.update(ref, {'status': status, 'providerResponse': response.trim(), 'respondedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
      if (reminderSnap.exists) {
        final terminalReminderStatus = {'rejected', 'cancelled_by_vet'}.contains(status)
            ? 'dismissed'
            : {'completed', 'no_show'}.contains(status) ? 'completed' : 'pending';
        tx.update(reminderRef, {'description': 'Appointment status: ${status.replaceAll('_', ' ')}.', 'status': terminalReminderStatus, 'updatedAt': FieldValue.serverTimestamp(), if (terminalReminderStatus == 'completed') 'completedAt': FieldValue.serverTimestamp()});
      }
      if (slotSnap.exists && slotSnap.data()?['appointmentId'] == appointment.id) {
        if (status == 'confirmed') {
          tx.update(slotRef, {'status': 'booked', 'updatedAt': FieldValue.serverTimestamp()});
        } else if ({'rejected', 'cancelled_by_vet'}.contains(status)) {
          tx.update(slotRef, {'status': 'available', 'appointmentId': FieldValue.delete(), 'reservedByUid': FieldValue.delete(), 'updatedAt': FieldValue.serverTimestamp()});
        }
      }
    });
  }
}
