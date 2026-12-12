// Session-only demonstration authentication for Assignment 3.
//
// Accounts are intentionally held in memory only. This is suitable for
// demonstrating registration and credential checks in A3, but it is not a
// substitute for a secure backend or Firebase Authentication.
enum LocalAuthResult {
  success,
  invalidName,
  invalidEmail,
  invalidPassword,
  emailAlreadyRegistered,
  accountNotFound,
  incorrectPassword,
}

class LocalUser {
  final String displayName;
  final String email;

  const LocalUser({
    required this.displayName,
    required this.email,
  });
}

class _LocalAccount {
  final String displayName;
  final String email;
  final String password;

  const _LocalAccount({
    required this.displayName,
    required this.email,
    required this.password,
  });

  LocalUser toUser() => LocalUser(
        displayName: displayName,
        email: email,
      );
}

class LocalAuthService {
  LocalAuthService._();

  static final Map<String, _LocalAccount> _accounts = {};
  static LocalUser? _currentUser;

  static final RegExp _emailPattern =
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool get isAuthenticated => _currentUser != null;

  static LocalUser? get currentUser => _currentUser;

  /// Registers a unique account and signs it in for this app process.
  static LocalAuthResult register({
    required String displayName,
    required String email,
    required String password,
  }) {
    final normalizedName = displayName.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedName.isEmpty) return LocalAuthResult.invalidName;
    if (!_emailPattern.hasMatch(normalizedEmail)) {
      return LocalAuthResult.invalidEmail;
    }
    if (password.length < 8) return LocalAuthResult.invalidPassword;
    if (_accounts.containsKey(normalizedEmail)) {
      return LocalAuthResult.emailAlreadyRegistered;
    }

    final account = _LocalAccount(
      displayName: normalizedName,
      email: normalizedEmail,
      password: password,
    );

    _accounts[normalizedEmail] = account;
    _currentUser = account.toUser();
    return LocalAuthResult.success;
  }

  /// Verifies that the email has been registered and the password matches.
  static LocalAuthResult signIn({
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();

    if (!_emailPattern.hasMatch(normalizedEmail)) {
      return LocalAuthResult.invalidEmail;
    }
    if (password.length < 8) return LocalAuthResult.invalidPassword;

    final account = _accounts[normalizedEmail];
    if (account == null) return LocalAuthResult.accountNotFound;
    if (account.password != password) {
      return LocalAuthResult.incorrectPassword;
    }

    _currentUser = account.toUser();
    return LocalAuthResult.success;
  }

  /// Ends the active session but retains registered accounts until app exit.
  static void signOut() {
    _currentUser = null;
  }

  /// Clears all process-memory data. Used to isolate automated tests.
  static void resetForTesting() {
    _accounts.clear();
    _currentUser = null;
  }
}
