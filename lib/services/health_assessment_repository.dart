import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/health_assessment.dart';

class HealthAssessmentRepository {
  HealthAssessmentRepository._();
  static final instance = HealthAssessmentRepository._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> _items(String petId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in first.');
    return _db.collection('users').doc(uid).collection('pets').doc(petId).collection('healthAssessments');
  }
  Stream<List<HealthAssessment>> watch(String petId) => _items(petId).orderBy('createdAt', descending: true).limit(50).snapshots().map((s) => s.docs.map((d) => HealthAssessment.fromMap(d.id, d.data())).toList());
  Future<void> save(String petId, {required List<String> symptoms, required int durationDays, required int severity, required String notes, required String urgency, required String explanation}) async {
    if (symptoms.isEmpty || durationDays < 0 || durationDays > 60 || severity < 1 || severity > 5 || notes.length > 1000) throw ArgumentError('Check the assessment details and try again.');
    await _items(petId).add({'symptoms': symptoms, 'durationDays': durationDays, 'severity': severity, 'notes': notes.trim(), 'urgency': urgency, 'explanation': explanation, 'createdAt': FieldValue.serverTimestamp()});
  }
}
