import 'package:firebase_auth/firebase_auth.dart';
import 'profile_repository.dart';

// Firebase Email/Password authentication used by the A4 application.
class FirebaseAuthService {
  FirebaseAuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      // Keeps widget tests that construct VetAwareApp without Firebase safe.
      return null;
    }
  }

  static bool get isSignedIn => currentUser != null;

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final user = credential.user;
    if (user != null) await ProfileRepository.instance.ensureFor(user);
    return credential;
  }

  static Future<UserCredential> createAccount({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    await credential.user?.reload();
    final user = _auth.currentUser;
    if (user != null) await ProfileRepository.instance.ensureFor(user);
    return credential;
  }

  static Future<void> sendPasswordReset(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) throw ArgumentError('Enter your email address.');
    await _auth.sendPasswordResetEmail(email: normalized);
  }

  static Future<void> signOut() => _auth.signOut();
}
