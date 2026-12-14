import 'firestore_value.dart';

class AvailabilitySlot {
  final String id, status;
  final DateTime startAt, endAt;
  final String? appointmentId, reservedByUid;

  const AvailabilitySlot({required this.id, required this.status, required this.startAt, required this.endAt, this.appointmentId, this.reservedByUid});

  factory AvailabilitySlot.fromMap(String id, Map<String, dynamic> data) => AvailabilitySlot(
        id: id, status: data['status'] as String? ?? 'unavailable', startAt: dateTimeFromFirestore(data['startAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        endAt: dateTimeFromFirestore(data['endAt']) ?? DateTime.fromMillisecondsSinceEpoch(0), appointmentId: data['appointmentId'] as String?, reservedByUid: data['reservedByUid'] as String?,
      );
}
