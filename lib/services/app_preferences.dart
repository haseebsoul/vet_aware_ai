import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import 'firebase_auth_service.dart';
import 'sound_service.dart';

/// Small, non-sensitive preferences only. Never store passwords/tokens here.
/// Theme, sound and search are keyed per user so accounts don't leak into
/// each other. "Remember me" stores only the email address, never a password.
class AppPreferences {
  AppPreferences._();
  static final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  static const _searchPrefix = 'vetaware_last_pet_search_';
  static const _accentPrefix = 'vetaware_accent_'; // legacy, migrated
  static const _themePrefix = 'vetaware_theme_';
  static const _notifPrefix = 'vetaware_notifications_';
  static const _soundProfilePrefix = 'vetaware_sound_profile_';
  static const _soundMutedPrefix = 'vetaware_sound_muted_';
  static const _soundVolumePrefix = 'vetaware_sound_volume_';
  static const _hapticsPrefix = 'vetaware_haptics_';
  static const _rememberEmailKey = 'vetaware_remembered_email';
  static const _aiConsentPrefix = 'vetaware_ai_consent_';

  static String _lastSearchQuery = '';
  static String get lastSearchQuery => _lastSearchQuery;

  /// Live theme; MaterialApp rebuilds when this changes.
  static final ValueNotifier<VetThemeId> theme = ValueNotifier<VetThemeId>(
    VetThemeId.ivoryBurgundy,
  );

  /// Legacy accent notifier kept in sync for existing callers/tests.
  static final ValueNotifier<AccentTheme> accent = ValueNotifier<AccentTheme>(
    AccentTheme.burgundy,
  );
  static final ValueNotifier<bool> notificationsEnabled = ValueNotifier<bool>(
    true,
  );
  static final ValueNotifier<SoundProfile> soundProfile =
      ValueNotifier<SoundProfile>(SoundProfile.soft);
  static final ValueNotifier<bool> soundMuted = ValueNotifier<bool>(false);
  static final ValueNotifier<double> soundVolume = ValueNotifier<double>(0.8);
  static final ValueNotifier<bool> hapticsEnabled = ValueNotifier<bool>(true);

  static String get _uid => FirebaseAuthService.currentUser?.uid ?? 'guest';

  static Future<void> initialize() => loadForUser(_uid);

  static Future<void> loadForUser(String userId) async {
    try {
      _lastSearchQuery = await _prefs.getString('$_searchPrefix$userId') ?? '';
      final savedTheme = await _prefs.getString('$_themePrefix$userId');
      // Migrate a legacy accent choice into the new theme system.
      theme.value = VetThemeId.fromName(
        savedTheme ?? await _prefs.getString('$_accentPrefix$userId'),
      );
      accent.value = _accentFor(theme.value);
      notificationsEnabled.value =
          await _prefs.getBool('$_notifPrefix$userId') ?? true;
      soundProfile.value = SoundProfile.fromName(
        await _prefs.getString('$_soundProfilePrefix$userId'),
      );
      soundMuted.value =
          await _prefs.getBool('$_soundMutedPrefix$userId') ?? false;
      soundVolume.value =
          (await _prefs.getDouble('$_soundVolumePrefix$userId') ?? 0.8).clamp(
            0.0,
            1.0,
          );
      hapticsEnabled.value =
          await _prefs.getBool('$_hapticsPrefix$userId') ?? true;
    } catch (_) {
      // Preferences must never block startup (e.g. in widget tests).
    }
  }

  static AccentTheme _accentFor(VetThemeId id) => switch (id) {
    VetThemeId.ivoryBurgundy => AccentTheme.burgundy,
    VetThemeId.sageEarth => AccentTheme.emerald,
    VetThemeId.butterAmber => AccentTheme.yellow,
    VetThemeId.midnight => AccentTheme.lavender,
  };

  static Future<void> setTheme(VetThemeId value, {String? userId}) async {
    theme.value = value;
    accent.value = _accentFor(value);
    try {
      await _prefs.setString('$_themePrefix${userId ?? _uid}', value.name);
    } catch (_) {}
  }

  static Future<void> setAccent(AccentTheme value, {String? userId}) =>
      setTheme(VetThemeId.fromName(value.name), userId: userId);

  static Future<void> setNotifications(bool value, {String? userId}) async {
    notificationsEnabled.value = value;
    try {
      await _prefs.setBool('$_notifPrefix${userId ?? _uid}', value);
    } catch (_) {}
  }

  static Future<void> setSoundProfile(
    SoundProfile value, {
    String? userId,
  }) async {
    soundProfile.value = value;
    try {
      await _prefs.setString(
        '$_soundProfilePrefix${userId ?? _uid}',
        value.name,
      );
    } catch (_) {}
  }

  static Future<void> setSoundMuted(bool value, {String? userId}) async {
    soundMuted.value = value;
    try {
      await _prefs.setBool('$_soundMutedPrefix${userId ?? _uid}', value);
    } catch (_) {}
  }

  static Future<void> setSoundVolume(double value, {String? userId}) async {
    soundVolume.value = value.clamp(0.0, 1.0);
    try {
      await _prefs.setDouble(
        '$_soundVolumePrefix${userId ?? _uid}',
        soundVolume.value,
      );
    } catch (_) {}
  }

  static Future<void> setHaptics(bool value, {String? userId}) async {
    hapticsEnabled.value = value;
    try {
      await _prefs.setBool('$_hapticsPrefix${userId ?? _uid}', value);
    } catch (_) {}
  }

  /// Remember-me: email only, device-wide (used to prefill sign-in).
  static Future<String?> rememberedEmail() async {
    try {
      return await _prefs.getString(_rememberEmailKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setRememberedEmail(String? email) async {
    try {
      if (email == null || email.trim().isEmpty) {
        await _prefs.remove(_rememberEmailKey);
      } else {
        await _prefs.setString(_rememberEmailKey, email.trim().toLowerCase());
      }
    } catch (_) {}
  }

  static Future<String> loadLastPetSearch(String userId) async {
    _lastSearchQuery = await _prefs.getString('$_searchPrefix$userId') ?? '';
    return _lastSearchQuery;
  }

  static Future<void> saveLastPetSearch(String userId, String query) async {
    _lastSearchQuery = query;
    try {
      await _prefs.setString('$_searchPrefix$userId', query);
    } catch (_) {}
  }

  static Future<void> clearLastPetSearch(String userId) async {
    _lastSearchQuery = '';
    try {
      await _prefs.remove('$_searchPrefix$userId');
    } catch (_) {}
  }

  /// Explicit consent for external AI processing (the `aiChat` callable),
  /// keyed per uid so one account's consent never covers another. The
  /// Consent is stored locally for UI state and on the user's Firestore
  /// profile so every secure AI backend can enforce the same opt-in/opt-out.
  static Future<bool> aiConsent({String? userId}) async {
    try {
      return await _prefs.getBool('$_aiConsentPrefix${userId ?? _uid}') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setAiConsent(bool value, {String? userId}) async {
    String? uid = userId;
    if (uid == null) {
      try {
        uid = FirebaseAuthService.currentUser?.uid;
      } catch (_) {
        uid = null;
      }
    }
    final localUserId = uid ?? 'guest';
    try {
      await _prefs.setBool('$_aiConsentPrefix$localUserId', value);
    } catch (_) {}

    if (uid == null || uid.isEmpty || uid == 'guest') return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'aiConsent': value,
        'aiConsentUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Keep the local preference, but secure AI backends require the
      // persisted profile consent to be true before processing a request.
    }
  }

  /// Logout: drop in-memory local state so the next account starts clean.
  /// Saved per-user values stay stored under their uid.
  static void clearSessionLocalState() {
    _lastSearchQuery = '';
    theme.value = VetThemeId.ivoryBurgundy;
    accent.value = AccentTheme.burgundy;
    notificationsEnabled.value = true;
    soundProfile.value = SoundProfile.soft;
    soundMuted.value = false;
    soundVolume.value = 0.8;
    hapticsEnabled.value = true;
  }
}
