import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/health_record.dart';

class HealthRecordRepository {
  HealthRecordRepository._();
  static final instance = HealthRecordRepository._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> _records(String petId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in first.');
    if (petId.isEmpty) throw ArgumentError('This pet is missing its record ID.');
    return _db.collection('users').doc(uid).collection('pets').doc(petId).collection('healthRecords');
  }
  Stream<List<HealthRecord>> watch(String petId) => _records(petId).orderBy('recordedAt', descending: true).limit(100).snapshots().map((s) => s.docs.map((d) => HealthRecord.fromMap(d.id, d.data())).toList());
  Future<void> save(String petId, HealthRecord record) async {
    if (record.title.trim().isEmpty || record.title.trim().length > 100 || record.description.length > 2000) throw ArgumentError('Enter a title and keep notes under 2,000 characters.');
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in first.');
    final collection = _records(petId);
    final ref = record.id == null ? collection.doc() : collection.doc(record.id);
    final batch = _db.batch();
    final data = record.toMap(uid);
    if (record.id == null) {
      batch.set(ref, {...data, 'createdByUid': uid, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      batch.update(ref, data);
    }
    final reminder = _db.collection('users').doc(uid).collection('reminders').doc('record_${ref.id}');
    if (record.dueAt != null) {
      batch.set(reminder, {
        'ownerUid': uid, 'petId': petId, 'title': '${record.title.trim()} due',
        'description': 'Reminder from this pet health record.', 'type': record.type,
        'sourceRecordId': ref.id, 'dueAt': Timestamp.fromDate(record.dueAt!.toUtc()),
        'status': 'pending', 'updatedAt': FieldValue.serverTimestamp(),
        if (record.id == null) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else if (record.id != null) {
      batch.set(reminder, {'status': 'dismissed', 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    }
    await batch.commit();
  }
  Future<void> delete(String petId, String id) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in first.');
    final reminder = _db.collection('users').doc(uid).collection('reminders').doc('record_$id');
    final reminderSnapshot = await reminder.get();
    final batch = _db.batch()..delete(_records(petId).doc(id));
    if (reminderSnapshot.exists) batch.update(reminder, {'status': 'dismissed', 'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
  }
}
