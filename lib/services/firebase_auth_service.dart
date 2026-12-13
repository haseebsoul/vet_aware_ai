import 'package:firebase_auth/firebase_auth.dart';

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
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    await credential.user?.reload();
    return credential;
  }

  static Future<void> signOut() => _auth.signOut();
}
