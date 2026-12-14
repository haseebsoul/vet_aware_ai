import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_value.dart';

class HealthRecord {
  final String? id;
  final String type;
  final String title;
  final String description;
  final DateTime recordedAt;
  final DateTime? dueAt;
  final String? medicationName;
  final String? dosageText;
  final String? frequencyText;
  final String? durationText;
  final String createdByUid;

  const HealthRecord({this.id, required this.type, required this.title, this.description = '', required this.recordedAt, this.dueAt, this.medicationName, this.dosageText, this.frequencyText, this.durationText, this.createdByUid = ''});

  factory HealthRecord.fromMap(String id, Map<String, dynamic> data) => HealthRecord(
        id: id, type: data['type'] as String? ?? 'note', title: data['title'] as String? ?? '',
        description: data['description'] as String? ?? '', recordedAt: dateTimeFromFirestore(data['recordedAt']) ?? DateTime.now(),
        dueAt: dateTimeFromFirestore(data['dueAt']), medicationName: data['medicationName'] as String?,
        dosageText: data['dosageText'] as String?, frequencyText: data['frequencyText'] as String?, durationText: data['durationText'] as String?,
        createdByUid: data['createdByUid'] as String? ?? '',
      );

  Map<String, dynamic> toMap(String uid) => {
        'type': type, 'title': title.trim(), 'description': description.trim(),
        'recordedAt': timestampFromDateTime(recordedAt), 'dueAt': dueAt == null ? null : timestampFromDateTime(dueAt!),
        'medicationName': medicationName?.trim(), 'dosageText': dosageText?.trim(),
        'frequencyText': frequencyText?.trim(), 'durationText': durationText?.trim(), 'createdByUid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
