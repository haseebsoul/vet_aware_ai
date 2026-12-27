import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'entry_session.dart';

/// Account role chosen at sign-up, stored in Firestore `users/{uid}.role`.
///
/// Deliberately only owner/doctor: there is no self-service admin.
/// `admin` (and clinic/shelter/vendor) can only be granted by an
/// existing admin or in the Firebase console, and [fromValue] maps
/// every non-doctor value — `admin` included — back to owner, so a
/// crafted sign-up argument can never create an admin account.
enum UserRole {
  owner('owner', 'Pet owner'),
  doctor('doctor', 'Doctor');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole fromValue(String? value) =>
      value == 'doctor' ? UserRole.doctor : UserRole.owner;
}

/// Firebase email/password authentication. All identity shown in the UI
/// comes from here — never hardcoded.
class FirebaseAuthService {
  FirebaseAuthService._();
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null; // widget tests without Firebase
    }
  }

  static bool get isSignedIn => currentUser != null;
  static String? get uid => currentUser?.uid;
  static String get email => currentUser?.email ?? '';

  // Last role read for the signed-in account, keyed by uid so an
  // account switch can never reuse the previous account's role. Lets
  // the route guard decide synchronously on navigation/refresh
  // instead of flashing a spinner (or the wrong dashboard) while
  // Firestore answers; the guard still re-reads in the background.
  static String? _cachedRoleUid;
  static String? _cachedRoleValue;

  /// Cached role for the current account, or null when unknown (the
  /// caller should then await [fetchRoleValue]).
  static String? get cachedRoleValue =>
      _cachedRoleUid != null && _cachedRoleUid == uid ? _cachedRoleValue : null;

  static void _cacheRole(String uid, String role) {
    _cachedRoleUid = uid;
    _cachedRoleValue = role;
  }

  static void _clearCachedRole() {
    _cachedRoleUid = null;
    _cachedRoleValue = null;
  }

  /// Real display name, falling back to the email prefix — never a fake name.
  static String get displayName {
    final user = currentUser;
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final mail = user?.email ?? '';
    if (mail.contains('@')) return mail.split('@').first;
    return 'Pet owner';
  }

  static String get firstName => displayName.split(' ').first;

  static Stream<User?> get authStateChanges {
    try {
      return _auth.authStateChanges();
    } catch (_) {
      return Stream<User?>.value(null);
    }
  }

  static Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  static Future<UserCredential> createAccount({
    required String displayName,
    required String email,
    required String password,
    UserRole role = UserRole.owner,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    await credential.user?.reload();
    final user = credential.user;
    if (user != null) {
      await saveUserProfile(
        uid: user.uid,
        displayName: displayName.trim(),
        email: email.trim().toLowerCase(),
        role: role,
      );
    }
    return credential;
  }

  /// Writes/merges the profile document at `users/{uid}` (role included).
  /// Firestore rules already restrict this doc to its owner.
  static Future<void> saveUserProfile({
    required String uid,
    required String displayName,
    required String email,
    required UserRole role,
  }) async {
    final db = FirebaseFirestore.instance;
    await db.collection('users').doc(uid).set({
      'displayName': displayName,
      'email': email,
      'role': role.value,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (role == UserRole.doctor) {
      // Public registered-doctor entry so owners can find and book
      // this doctor; verification stays admin-controlled.
      final entry = db.collection('doctors').doc(uid);
      final existing = await entry.get();
      await entry.set({
        'name': displayName,
        if (!existing.exists) 'verified': false,
      }, SetOptions(merge: true));
    }
    if (uid == FirebaseAuthService.uid) _cacheRole(uid, role.value);
  }

  /// Role from `users/{uid}`; defaults to owner for legacy accounts.
  /// Never returns an admin role — see [UserRole].
  static Future<UserRole> fetchRole() async =>
      UserRole.fromValue(await fetchRoleValue());

  /// Raw role string ('owner' | 'doctor' | 'admin'); admin is granted
  /// only via Firestore console / existing admin (see firestore.rules).
  ///
  /// Returns the cached role for this account unless [forceRefresh];
  /// a successful read updates the cache. A missing profile document
  /// (legacy account, or the brief window during sign-up) reads as
  /// owner but is not cached, and a failed read falls back to the
  /// cached role when there is one so going offline cannot demote a
  /// doctor/admin mid-session.
  static Future<String> fetchRoleValue({bool forceRefresh = false}) async {
    final user = currentUser;
    if (user == null) return 'owner';
    if (!forceRefresh) {
      final cached = cachedRoleValue;
      if (cached != null) return cached;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final role = doc.data()?['role'] as String?;
      if (role == null) return 'owner';
      // The account may have switched while the read was in flight;
      // only cache a role for the account it belongs to.
      if (uid == user.uid) _cacheRole(user.uid, role);
      return role;
    } catch (_) {
      return cachedRoleValue ?? 'owner';
    }
  }

  static Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());

  static Future<void> signOut() async {
    _clearCachedRole();
    EntrySession.clear();
    await _auth.signOut();
  }

  /// Safe, non-enumerating error messages for the UI.
  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled. Contact support.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => 'Email or password is incorrect.',
        'email-already-in-use' =>
          'An account with this email already exists. Try signing in.',
        'weak-password' =>
          'Choose a stronger password (at least 8 characters).',
        'too-many-requests' => 'Too many attempts. Please wait and try again.',
        'network-request-failed' =>
          'Network error. Check your connection and try again.',
        'operation-not-allowed' =>
          'Email sign-in is not enabled for this app yet.',
        _ => 'Something went wrong. Please try again.',
      };
    }
    return 'Something went wrong. Please try again.';
  }
}
