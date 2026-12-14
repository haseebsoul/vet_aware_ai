import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_value.dart';

class CareReminder {
  final String? id;
  final String? petId;
  final String title;
  final String description;
  final String type;
  final DateTime dueAt;
  final String status;

  const CareReminder({this.id, this.petId, required this.title, this.description = '', this.type = 'general', required this.dueAt, this.status = 'pending'});

  factory CareReminder.fromMap(String id, Map<String, dynamic> data) => CareReminder(
        id: id, petId: data['petId'] as String?, title: data['title'] as String? ?? '',
        description: data['description'] as String? ?? '', type: data['type'] as String? ?? 'general',
        dueAt: dateTimeFromFirestore(data['dueAt']) ?? DateTime.now(), status: data['status'] as String? ?? 'pending',
      );

  Map<String, dynamic> toMap(String uid) => {
        'ownerUid': uid, 'petId': petId, 'title': title.trim(), 'description': description.trim(),
        'type': type, 'dueAt': timestampFromDateTime(dueAt), 'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
