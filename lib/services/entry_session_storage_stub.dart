/// Non-web storage for the explicit-entry flag: process memory only,
/// so restarting the app always shows the welcome entry first and
/// the user explicitly continues/logs in again. (Web uses
/// sessionStorage instead — see entry_session_storage_web.dart.)
String? _enteredKey;

String? readEnteredKey() => _enteredKey;

void writeEnteredKey(String? key) => _enteredKey = key;
