import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/care_reminder.dart';

class ReminderRepository {
  ReminderRepository._();
  static final instance = ReminderRepository._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _items {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in first.');
    return _db.collection('users').doc(uid).collection('reminders');
  }
  Stream<List<CareReminder>> watch({bool includeCompleted = true}) => _items.orderBy('dueAt').limit(200).snapshots().map((s) => s.docs.map((d) => CareReminder.fromMap(d.id, d.data())).where((r) => includeCompleted || r.status == 'pending').toList());
  Future<void> save(CareReminder reminder) async {
    if (reminder.title.trim().isEmpty || reminder.title.length > 100 || reminder.description.length > 1000) throw ArgumentError('Enter a reminder title and keep notes under 1,000 characters.');
    final ref = reminder.id == null ? _items.doc() : _items.doc(reminder.id);
    final data = reminder.toMap(FirebaseAuth.instance.currentUser!.uid);
    if (reminder.id == null) data['createdAt'] = FieldValue.serverTimestamp();
    await ref.set(data, SetOptions(merge: true));
  }
  Future<void> setStatus(String id, String status) async {
    if (!{'pending', 'completed', 'dismissed'}.contains(status)) throw ArgumentError('Invalid reminder status.');
    await _items.doc(id).update({'status': status, 'updatedAt': FieldValue.serverTimestamp(), if (status == 'completed') 'completedAt': FieldValue.serverTimestamp()});
  }
  Future<void> delete(String id) => _items.doc(id).delete();
}
