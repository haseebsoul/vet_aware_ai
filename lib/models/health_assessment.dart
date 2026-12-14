import 'firestore_value.dart';

class HealthAssessment {
  final String id, urgency, explanation, notes;
  final List<String> symptoms;
  final int durationDays, severity;
  final DateTime createdAt;

  const HealthAssessment({required this.id, required this.urgency, required this.explanation, required this.symptoms, required this.durationDays, required this.severity, required this.createdAt, this.notes = ''});

  factory HealthAssessment.fromMap(String id, Map<String, dynamic> data) => HealthAssessment(
        id: id, urgency: data['urgency'] as String? ?? 'monitor', explanation: data['explanation'] as String? ?? '',
        symptoms: stringList(data['symptoms']), durationDays: (data['durationDays'] as num?)?.toInt() ?? 0,
        severity: (data['severity'] as num?)?.toInt() ?? 1, createdAt: dateTimeFromFirestore(data['createdAt']) ?? DateTime.now(), notes: data['notes'] as String? ?? '',
      );
}
