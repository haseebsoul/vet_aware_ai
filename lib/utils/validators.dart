/// Shared, unit-testable validators. Limits mirror firestore.rules.
class Validators {
  Validators._();

  static const int maxNameLength = 80;
  static const int maxBreedLength = 100;
  static const int maxNotesLength = 2000;
  static const int maxAge = 30;
  static const double maxWeightKg = 200;

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email.';
    if (!_email.hasMatch(v)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value, {bool isSignUp = false}) {
    final v = value ?? '';
    if (v.isEmpty) {
      return isSignUp ? 'Enter a password.' : 'Enter your password.';
    }
    if (v.length < 8) return 'Password must be at least 8 characters.';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    final v = value ?? '';
    if (v.isEmpty) return 'Confirm your password.';
    if (v != password) return 'Passwords do not match.';
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your full name.';
    if (v.length < 2) return 'Enter your full name.';
    if (v.length > maxNameLength) return 'Name is too long.';
    return null;
  }

  static String? petName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your pet name.';
    if (v.length > maxNameLength) {
      return 'Name must be $maxNameLength characters or less.';
    }
    return null;
  }

  static String? breed(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter the breed.';
    if (v.length > maxBreedLength) {
      return 'Breed must be $maxBreedLength characters or less.';
    }
    return null;
  }

  static String? age(String? value) {
    final v = value?.trim() ?? '';
    final parsed = int.tryParse(v);
    if (parsed == null) return 'Enter a whole number.';
    if (parsed < 0 || parsed > maxAge) {
      return 'Age must be between 0 and $maxAge.';
    }
    return null;
  }

  static String? weightKg(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional
    final parsed = double.tryParse(v);
    if (parsed == null || parsed <= 0 || parsed > maxWeightKg) {
      return 'Enter a weight between 0 and ${maxWeightKg.toInt()} kg.';
    }
    return null;
  }

  static String? notes(String? value) {
    if ((value?.length ?? 0) > maxNotesLength) {
      return 'Notes must be $maxNotesLength characters or less.';
    }
    return null;
  }

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
