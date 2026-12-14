import 'firestore_value.dart';

class Appointment {
  final String id, ownerUid, petId, petNameSnapshot, vetId, vetNameSnapshot, clinicNameSnapshot, slotId, reason, status;
  final String ownerNotes, providerResponse;
  final DateTime startAt, endAt;

  const Appointment({required this.id, required this.ownerUid, required this.petId, required this.petNameSnapshot, required this.vetId, required this.vetNameSnapshot, required this.clinicNameSnapshot, required this.slotId, required this.reason, required this.status, required this.startAt, required this.endAt, this.ownerNotes = '', this.providerResponse = ''});

  factory Appointment.fromMap(String id, Map<String, dynamic> data) => Appointment(
        id: id, ownerUid: data['ownerUid'] as String? ?? '', petId: data['petId'] as String? ?? '', petNameSnapshot: data['petNameSnapshot'] as String? ?? '',
        vetId: data['vetId'] as String? ?? '', vetNameSnapshot: data['vetNameSnapshot'] as String? ?? '', clinicNameSnapshot: data['clinicNameSnapshot'] as String? ?? '',
        slotId: data['slotId'] as String? ?? '', reason: data['reason'] as String? ?? '', status: data['status'] as String? ?? 'requested',
        startAt: dateTimeFromFirestore(data['startAt']) ?? DateTime.fromMillisecondsSinceEpoch(0), endAt: dateTimeFromFirestore(data['endAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        ownerNotes: data['ownerNotes'] as String? ?? '', providerResponse: data['providerResponse'] as String? ?? '',
      );
}
