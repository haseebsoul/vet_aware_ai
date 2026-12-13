import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_auth_service.dart';

// Small, non-sensitive preferences only. Never store passwords or tokens here.
class AppPreferences {
  AppPreferences._();

  static final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  static const String _searchKeyPrefix = 'vetaware_last_pet_search_';
  static String _lastSearchQuery = '';

  static String get lastSearchQuery => _lastSearchQuery;

  // Restore the last search preference after Firebase restores the user session.
  static Future<void> initialize() async {
    final userId = FirebaseAuthService.currentUser?.uid;
    if (userId != null) {
      await loadLastPetSearch(userId);
    }
  }

  static Future<String> loadLastPetSearch(String userId) async {
    _lastSearchQuery =
        await _preferences.getString('$_searchKeyPrefix$userId') ?? '';
    return _lastSearchQuery;
  }

  static Future<void> saveLastPetSearch(String userId, String query) async {
    _lastSearchQuery = query;
    await _preferences.setString('$_searchKeyPrefix$userId', query);
  }

  static Future<void> clearLastPetSearch(String userId) async {
    _lastSearchQuery = '';
    await _preferences.remove('$_searchKeyPrefix$userId');
  }
}
