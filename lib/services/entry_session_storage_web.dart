import 'dart:js_interop';

/// Web storage for the explicit-entry flag: `sessionStorage`, which
/// survives a page refresh in the same tab but is empty for a fresh
/// visitor / new tab / reopened browser. That is exactly the entry
/// rule: refresh after an explicit login/continue goes straight to
/// the role dashboard, a fresh visit shows the welcome entry first
/// even when Firebase still has a persisted session.
extension type _Storage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

@JS('sessionStorage')
external _Storage get _sessionStorage;

const String _key = 'vetaware.explicitEntryUid';

String? readEnteredKey() {
  try {
    return _sessionStorage.getItem(_key);
  } catch (_) {
    return null; // storage blocked: treat as fresh visitor
  }
}

void writeEnteredKey(String? key) {
  try {
    if (key == null) {
      _sessionStorage.removeItem(_key);
    } else {
      _sessionStorage.setItem(_key, key);
    }
  } catch (_) {
    // Storage blocked: in-process flag in EntrySession still applies
    // for this page load; a refresh will show the welcome entry.
  }
}
