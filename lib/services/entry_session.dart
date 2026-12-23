import 'entry_session_storage_stub.dart'
    if (dart.library.js_interop) 'entry_session_storage_web.dart'
    as storage;

/// Whether the user has *explicitly* entered the app in this
/// session flow — by signing in, registering, or tapping Continue
/// on the welcome entry — as opposed to merely having a persisted
/// Firebase session from an earlier visit.
///
/// A fresh visitor always sees the welcome/login entry first, even
/// with a restored doctor/admin session: no auto-enter into a
/// dashboard. Only after that explicit choice does refresh
/// persistence apply (web: `sessionStorage`, same tab; native:
/// same app process). The flag is keyed by account uid, so a
/// different restored account never inherits another account's
/// explicit entry.
abstract final class EntrySession {
  static String? _enteredKey;
  static bool _loaded = false;

  static void _ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    _enteredKey = storage.readEnteredKey();
  }

  /// True when [key] (account uid) explicitly entered this session.
  static bool hasEnteredFor(String? key) {
    if (key == null) return false;
    _ensureLoaded();
    return _enteredKey == key;
  }

  /// Record the explicit login / register / continue choice.
  static void markEntered(String key) {
    _loaded = true;
    _enteredKey = key;
    storage.writeEnteredKey(key);
  }

  /// Forget the explicit entry (sign-out, or a signed-out session
  /// observed by the route guard).
  static void clear() {
    _loaded = true;
    _enteredKey = null;
    storage.writeEnteredKey(null);
  }

  /// Test seam: each widget test starts as a fresh visitor.
  static void resetForTest() => clear();
}
