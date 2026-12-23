import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_auth_service.dart';

/// Firestore-backed organization workspace records.
///
/// Unlike the old generic personal planner, these records live in a
/// role-owned top-level workspace and are guarded by Firestore rules.
/// A clinic, shelter or vendor account can access only its own workspace.
class OrganizationWorkspaceRepository {
  OrganizationWorkspaceRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  String _requireUid() {
    final uid = FirebaseAuthService.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Sign in with an organization account first.');
    }
    return uid;
  }

  DocumentReference<Map<String, dynamic>> _workspace(String uid) =>
      _firestore.collection('organizationWorkspaces').doc(uid);

  CollectionReference<Map<String, dynamic>> _records(String uid) =>
      _workspace(uid).collection('records');

  Future<void> _requireRole(String expectedRole) async {
    final uid = _requireUid();
    final actualRole = await FirebaseAuthService.fetchRoleValue(
      forceRefresh: true,
    );
    if (actualRole != expectedRole) {
      throw StateError(
        'This workspace requires a $expectedRole account. '
        'The current account has role $actualRole.',
      );
    }

    final profile = await _firestore.collection('users').doc(uid).get();
    if (!profile.exists || profile.data()?['role'] != expectedRole) {
      throw StateError('The organization account profile is not valid.');
    }

    final ref = _workspace(uid);
    final existing = await ref.get();
    if (existing.exists && existing.data()?['role'] != expectedRole) {
      throw StateError('The existing workspace role does not match this account.');
    }
    await ref.set({
      'ownerUid': uid,
      'role': expectedRole,
      'updatedAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecords(String role) {
    final uid = _requireUid();
    return _records(uid)
        .where('role', isEqualTo: role)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<String> createRecord({
    required String role,
    required String category,
    required String title,
    required String detail,
    required String status,
  }) async {
    await _requireRole(role);
    final uid = _requireUid();
    final doc = await _records(uid).add({
      'ownerUid': uid,
      'role': role,
      'category': category,
      'title': title.trim(),
      'detail': detail.trim(),
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> updateStatus({
    required String role,
    required String recordId,
    required String status,
  }) async {
    await _requireRole(role);
    final uid = _requireUid();
    await _records(uid).doc(recordId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteRecord({
    required String role,
    required String recordId,
  }) async {
    await _requireRole(role);
    final uid = _requireUid();
    await _records(uid).doc(recordId).delete();
  }
}
