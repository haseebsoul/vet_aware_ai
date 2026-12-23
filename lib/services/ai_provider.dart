import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:http/http.dart' as http;

import '../models/pet.dart';
import 'firebase_auth_service.dart';

/// Secure AI chat client for VetAware.
///
/// There is deliberately NO provider key in the client. Live AI uses the
/// optional Firebase-authenticated Cloudflare Worker backend when
/// `VETAWARE_AI_WORKER_URL` is supplied at build time; otherwise it uses the
/// authenticated Firebase callable `aiChat`. Both backends re-check sign-in
/// and consent server-side. The Worker uses the Cloudflare Workers AI free
/// allocation and never exposes a model key to the app.
///
/// Until a callable reply actually succeeds, callers must not claim live
/// AI is available: on [AiUnavailableException] the UI falls back to the
/// clearly-labelled, rule-based guided triage.

/// One chat message. Roles are `user` / `assistant` for conversation
/// history; `system` is only ever produced by [AiContextBuilder].
class AiMessage {
  final String role;
  final String text;
  final DateTime createdAt;
  AiMessage({required this.role, required this.text, DateTime? createdAt})
    : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'role': role,
    'text': text,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory AiMessage.fromMap(Map<String, dynamic> map) => AiMessage(
    role: map['role']?.toString() ?? 'assistant',
    text: map['text']?.toString() ?? '',
    createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? ''),
  );
}

/// A live reply from the server callable. [provider]/[model] are whatever
/// the server reports (e.g. `gemini`); the client never chooses them.
class AiResponse {
  final String text;
  final String provider;
  final String model;
  const AiResponse({
    required this.text,
    required this.provider,
    required this.model,
  });
}

/// Why a live-AI request did not produce a reply. Messages are curated,
/// user-safe strings — raw provider/server errors are never surfaced.
enum AiFailureKind {
  /// Not signed in; the callable requires Firebase Auth.
  unauthenticated,

  /// Explicit consent for external AI processing was not given (or the
  /// server profile opt-out `aiConsent=false` blocked the request).
  consentRequired,

  /// Input broke the client/server size limits.
  invalidInput,

  /// Server per-user rate limit reached.
  rateLimited,

  /// Callable unavailable/unimplemented (not deployed, server secret not
  /// set, provider unreachable, empty reply, no Firebase app, …).
  /// Callers fall back to labelled guided triage.
  unavailable,
}

class AiException implements Exception {
  final AiFailureKind kind;
  final String message;
  const AiException(this.kind, this.message);
  @override
  String toString() => message;
}

/// The configured secure backend could not produce a live reply. This is the signal to
/// fall back to guided triage and label it as such.
class AiUnavailableException extends AiException {
  const AiUnavailableException([
    String message =
        'Live AI is unavailable right now (the secure AI service could '
        'not be reached or is not configured on the server).',
  ]) : super(AiFailureKind.unavailable, message);
}

/// Input limits, mirrored on the server (`functions/index.js` accepts
/// 1–20 messages, ≤4000 chars each, ≤20000 total). The client is stricter
/// so oversized input is rejected locally, before any network call.
class AiLimits {
  AiLimits._();

  /// Max characters for a single user-typed message.
  static const int maxInputChars = 2000;

  /// Max messages sent per request (history + system), server cap is 20.
  static const int maxMessages = 13;

  /// Max characters per sent message, server cap is 4000.
  static const int maxMessageChars = 2000;

  /// Max total characters per request, server cap is 20000.
  static const int maxTotalChars = 8000;
}

/// Token-efficient context: compact pet summary + bounded recent history.
class AiContextBuilder {
  AiContextBuilder._();

  static const int maxHistoryMessages = AiLimits.maxMessages - 1;
  static const int maxHistoryChars = 6000;
  static const int maxMessageChars = AiLimits.maxMessageChars;

  static const String systemPrompt =
      'You are VetAware, a pet-care assistant. You give general '
      'information and guidance only: you never diagnose, never prescribe '
      'medication or dosages, and you urge immediate veterinary care for '
      'emergency signs (difficulty breathing, collapse, seizure, heavy '
      'bleeding, suspected poisoning, inability to urinate, severe pain). '
      'Be concise, kind and practical. Ask one clarifying question at a '
      'time when information is missing.';

  static String petSummary(Pet? pet) {
    if (pet == null) return '';
    final parts = <String>[
      '${pet.name}, ${pet.species}',
      if (pet.breed.trim().isNotEmpty) pet.breed.trim(),
      'age ${pet.age}y',
      if (pet.gender != 'Unknown') pet.gender,
      if (pet.weightKg != null) '${pet.weightKg}kg',
      'vaccination: ${pet.vaccinationStatus.name}',
      if (pet.notes.trim().isNotEmpty) 'notes: ${_clip(pet.notes.trim(), 200)}',
    ];
    return 'Pet context: ${parts.join(', ')}.';
  }

  /// System prompt + pet summary + the most recent history that fits the
  /// character budget (oldest dropped first, each message clipped).
  /// Stored `system`-role entries are dropped: history can never inject
  /// its own system prompt.
  static List<AiMessage> build({Pet? pet, required List<AiMessage> history}) {
    final system = [
      systemPrompt,
      if (petSummary(pet).isNotEmpty) petSummary(pet),
    ].join(' ');
    final recent = <AiMessage>[];
    var budget = maxHistoryChars;
    for (final message in history.reversed) {
      if (recent.length >= maxHistoryMessages) break;
      if (message.role != 'user' && message.role != 'assistant') continue;
      final clipped = _clip(message.text.trim(), maxMessageChars);
      if (clipped.isEmpty) continue;
      if (clipped.length > budget && recent.isNotEmpty) break;
      budget -= clipped.length;
      recent.add(AiMessage(role: message.role, text: clipped));
    }
    return [AiMessage(role: 'system', text: system), ...recent.reversed];
  }

  static String _clip(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max - 1)}…';
}

/// Transport seam for tests: sends the callable payload and returns the
/// callable result data as a map. The production implementation is
/// [_configuredAiChat]; tests inject a fake so no Firebase/network is used.
typedef AiCallable = Future<Map<String, dynamic>> Function(
  Map<String, dynamic> payload,
);

Future<Map<String, dynamic>> _firebaseAiChat(
  Map<String, dynamic> payload,
) async {
  // Lazily resolved so constructing AiService (e.g. in widget tests or on
  // screens that only show a status label) never touches Firebase.
  final callable = FirebaseFunctions.instance.httpsCallable(
    'aiChat',
    options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
  );
  final result = await callable.call<Map<String, dynamic>>(payload);
  return result.data;
}

/// Optional Spark-compatible transport. The Worker holds the model binding;
/// the Flutter binary contains only its public URL, never a provider key.
Future<Map<String, dynamic>> _configuredAiChat(
  Map<String, dynamic> payload,
) async {
  const workerUrl = String.fromEnvironment('VETAWARE_AI_WORKER_URL');
  if (workerUrl.trim().isEmpty) return _firebaseAiChat(payload);

  final user = FirebaseAuthService.currentUser;
  final idToken = await user?.getIdToken();
  if (idToken == null || idToken.isEmpty) {
    throw const AiException(
      AiFailureKind.unauthenticated,
      'Sign in to use live AI.',
    );
  }

  final base = workerUrl.replaceFirst(RegExp(r'/+$'), '');
  final response = await http
      .post(
        Uri.parse('$base/v1/chat'),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      )
      .timeout(const Duration(seconds: 60));

  if (response.statusCode == 200) {
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const AiUnavailableException();
  }

  dynamic decoded;
  try {
    decoded = jsonDecode(response.body);
  } catch (_) {
    decoded = null;
  }
  final error = decoded is Map ? decoded['error'] : null;
  final code = error is Map ? error['code']?.toString() : null;
  if (response.statusCode == 401 || code == 'unauthenticated') {
    throw const AiException(
      AiFailureKind.unauthenticated,
      'Sign in to use live AI.',
    );
  }
  if (response.statusCode == 403 || code == 'consent-required') {
    throw const AiException(
      AiFailureKind.consentRequired,
      'AI processing is not consented to, so nothing was sent.',
    );
  }
  if (response.statusCode == 400 || code == 'invalid-argument') {
    throw const AiException(
      AiFailureKind.invalidInput,
      'That conversation is too long or contains invalid messages.',
    );
  }
  if (response.statusCode == 429 || code == 'resource-exhausted') {
    throw const AiException(
      AiFailureKind.rateLimited,
      'The free AI request limit has been reached. Try again later.',
    );
  }
  throw const AiUnavailableException();
}

/// Live-AI facade over the `aiChat` callable.
///
/// Gates, in order, before any network call: signed-in user, explicit
/// consent, input limits. The server re-checks all three; the client
/// checks exist so the UI can explain itself and never send data the
/// user did not agree to share. There are no client retries — the server
/// rate-limits, and the UI offers guided triage instead of hammering it.
class AiService {
  final AiCallable _callable;
  final bool Function() _isSignedIn;

  AiService({AiCallable? callable, bool Function()? isSignedIn})
    : _callable = callable ?? _configuredAiChat,
      _isSignedIn = isSignedIn ?? (() => FirebaseAuthService.isSignedIn);

  bool get isSignedIn => _isSignedIn();

  /// Honest pre-flight label: availability is only known once a call
  /// succeeds, so this never claims live AI is up.
  String get statusLabel => isSignedIn
      ? 'Live AI runs on our secure server when available — otherwise '
            'guided triage (rule-based).'
      : 'Sign in for live AI (secure server) — guided triage '
            '(rule-based) works without an account.';

  /// Sends [history] (ending with the new user message) to `aiChat`.
  ///
  /// Throws [AiException] with kind unauthenticated / consentRequired /
  /// invalidInput / rateLimited, or [AiUnavailableException] when the
  /// callable is unavailable or unimplemented.
  Future<AiResponse> reply({
    Pet? pet,
    required List<AiMessage> history,
    required bool consentGiven,
  }) async {
    if (!isSignedIn) {
      throw const AiException(
        AiFailureKind.unauthenticated,
        'Sign in to use live AI — it runs through your account so usage '
        'can be rate-limited and audited.',
      );
    }
    if (!consentGiven) {
      throw const AiException(
        AiFailureKind.consentRequired,
        'Consent is required before your message is sent for AI '
        'processing.',
      );
    }
    final userMessages = history.where((m) => m.role == 'user').toList();
    if (userMessages.isEmpty || userMessages.last.text.trim().isEmpty) {
      throw const AiException(
        AiFailureKind.invalidInput,
        'Type a message first.',
      );
    }
    if (userMessages.last.text.trim().length > AiLimits.maxInputChars) {
      throw const AiException(
        AiFailureKind.invalidInput,
        'That message is too long for AI chat '
        '(limit ${AiLimits.maxInputChars} characters). '
        'Please shorten it.',
      );
    }

    final messages = AiContextBuilder.build(pet: pet, history: history);
    final payload = <String, dynamic>{
      'consent': true,
      'petContext': AiContextBuilder.petSummary(pet),
      'messages': [
        for (final m in messages) {'role': m.role, 'content': m.text},
      ],
    };
    _validatePayload(payload);

    final Map<String, dynamic> data;
    try {
      data = await _callable(payload);
    } on FirebaseFunctionsException catch (e) {
      throw _mapFunctionsException(e);
    } on AiException {
      rethrow;
    } catch (_) {
      // No Firebase app, network failure, malformed result, … — all mean
      // "no live reply"; details stay out of the UI.
      throw const AiUnavailableException();
    }

    final text = data['text']?.toString().trim() ?? '';
    if (text.isEmpty) throw const AiUnavailableException();
    return AiResponse(
      text: text,
      provider: data['provider']?.toString() ?? 'server',
      model: data['model']?.toString() ?? '',
    );
  }

  /// Defence in depth: never send a payload the server would reject.
  static void _validatePayload(Map<String, dynamic> payload) {
    final messages = payload['messages'] as List;
    var total = 0;
    for (final m in messages) {
      final content = (m as Map)['content'] as String;
      total += content.length;
      if (content.length > AiLimits.maxMessageChars &&
          (m)['role'] != 'system') {
        throw const AiException(
          AiFailureKind.invalidInput,
          'That message is too long for AI chat. Please shorten it.',
        );
      }
    }
    if (messages.isEmpty ||
        messages.length > AiLimits.maxMessages ||
        total > AiLimits.maxTotalChars) {
      throw const AiException(
        AiFailureKind.invalidInput,
        'This conversation is too long to send. Start a new conversation '
        'or use guided triage.',
      );
    }
  }

  static AiException _mapFunctionsException(FirebaseFunctionsException e) {
    final details = e.details;
    final detailCode = details is Map ? details['code']?.toString() : null;
    return switch (e.code) {
      'unauthenticated' => const AiException(
        AiFailureKind.unauthenticated,
        'Sign in to use live AI — it runs through your account so usage '
        'can be rate-limited and audited.',
      ),
      'failed-precondition' when detailCode == 'consent-required' =>
        const AiException(
          AiFailureKind.consentRequired,
          'AI processing is not consented to (or is turned off in your '
          'profile), so nothing was sent.',
        ),
      'invalid-argument' => const AiException(
        AiFailureKind.invalidInput,
        'That message could not be sent (it may be too long). '
        'Please shorten it and try again.',
      ),
      'resource-exhausted' => const AiException(
        AiFailureKind.rateLimited,
        'Live AI rate limit reached. Please wait a bit, or use guided '
        'triage meanwhile.',
      ),
      // 'unimplemented' (server secret unset / function not deployed),
      // 'not-found', 'unavailable', 'internal', 'deadline-exceeded', …
      _ => const AiUnavailableException(),
    };
  }
}
), '');
  final response = await http.post(
    Uri.parse('$base/v1/chat'),
    headers: {
      'Authorization': 'Bearer $idToken',
      'Content-Type': 'application/json',
    },
    body: jsonEncode(payload),
  );

  if (response.statusCode == 200) {
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const AiUnavailableException();
  }

  final dynamic decoded = jsonDecode(response.body);
  final error = decoded is Map ? decoded['error'] : null;
  final code = error is Map ? error['code']?.toString() : null;
  if (response.statusCode == 401 || code == 'unauthenticated') {
    throw const AiException(
      AiFailureKind.unauthenticated,
      'Sign in to use live AI.',
    );
  }
  if (response.statusCode == 403 || code == 'consent-required') {
    throw const AiException(
      AiFailureKind.consentRequired,
      'AI processing is not consented to, so nothing was sent.',
    );
  }
  if (response.statusCode == 400 || code == 'invalid-argument') {
    throw const AiException(
      AiFailureKind.invalidInput,
      'That conversation is too long or contains invalid messages.',
    );
  }
  if (response.statusCode == 429 || code == 'resource-exhausted') {
    throw const AiException(
      AiFailureKind.rateLimited,
      'The free AI request limit has been reached. Try again later.',
    );
  }
  throw const AiUnavailableException();
}

/// Live-AI facade over the `aiChat` callable.
///
/// Gates, in order, before any network call: signed-in user, explicit
/// consent, input limits. The server re-checks all three; the client
/// checks exist so the UI can explain itself and never send data the
/// user did not agree to share. There are no client retries — the server
/// rate-limits, and the UI offers guided triage instead of hammering it.
class AiService {
  final AiCallable _callable;
  final bool Function() _isSignedIn;

  AiService({AiCallable? callable, bool Function()? isSignedIn})
    : _callable = callable ?? _firebaseAiChat,
      _isSignedIn = isSignedIn ?? (() => FirebaseAuthService.isSignedIn);

  bool get isSignedIn => _isSignedIn();

  /// Honest pre-flight label: availability is only known once a call
  /// succeeds, so this never claims live AI is up.
  String get statusLabel => isSignedIn
      ? 'Live AI runs on our secure server when available — otherwise '
            'guided triage (rule-based).'
      : 'Sign in for live AI (secure server) — guided triage '
            '(rule-based) works without an account.';

  /// Sends [history] (ending with the new user message) to `aiChat`.
  ///
  /// Throws [AiException] with kind unauthenticated / consentRequired /
  /// invalidInput / rateLimited, or [AiUnavailableException] when the
  /// callable is unavailable or unimplemented.
  Future<AiResponse> reply({
    Pet? pet,
    required List<AiMessage> history,
    required bool consentGiven,
  }) async {
    if (!isSignedIn) {
      throw const AiException(
        AiFailureKind.unauthenticated,
        'Sign in to use live AI — it runs through your account so usage '
        'can be rate-limited and audited.',
      );
    }
    if (!consentGiven) {
      throw const AiException(
        AiFailureKind.consentRequired,
        'Consent is required before your message is sent for AI '
        'processing.',
      );
    }
    final userMessages = history.where((m) => m.role == 'user').toList();
    if (userMessages.isEmpty || userMessages.last.text.trim().isEmpty) {
      throw const AiException(
        AiFailureKind.invalidInput,
        'Type a message first.',
      );
    }
    if (userMessages.last.text.trim().length > AiLimits.maxInputChars) {
      throw const AiException(
        AiFailureKind.invalidInput,
        'That message is too long for AI chat '
        '(limit ${AiLimits.maxInputChars} characters). '
        'Please shorten it.',
      );
    }

    final messages = AiContextBuilder.build(pet: pet, history: history);
    final payload = <String, dynamic>{
      'consent': true,
      'messages': [
        for (final m in messages) {'role': m.role, 'content': m.text},
      ],
    };
    _validatePayload(payload);

    final Map<String, dynamic> data;
    try {
      data = await _callable(payload);
    } on FirebaseFunctionsException catch (e) {
      throw _mapFunctionsException(e);
    } on AiException {
      rethrow;
    } catch (_) {
      // No Firebase app, network failure, malformed result, … — all mean
      // "no live reply"; details stay out of the UI.
      throw const AiUnavailableException();
    }

    final text = data['text']?.toString().trim() ?? '';
    if (text.isEmpty) throw const AiUnavailableException();
    return AiResponse(
      text: text,
      provider: data['provider']?.toString() ?? 'server',
      model: data['model']?.toString() ?? '',
    );
  }

  /// Defence in depth: never send a payload the server would reject.
  static void _validatePayload(Map<String, dynamic> payload) {
    final messages = payload['messages'] as List;
    var total = 0;
    for (final m in messages) {
      final content = (m as Map)['content'] as String;
      total += content.length;
      if (content.length > AiLimits.maxMessageChars &&
          (m)['role'] != 'system') {
        throw const AiException(
          AiFailureKind.invalidInput,
          'That message is too long for AI chat. Please shorten it.',
        );
      }
    }
    if (messages.isEmpty ||
        messages.length > AiLimits.maxMessages ||
        total > AiLimits.maxTotalChars) {
      throw const AiException(
        AiFailureKind.invalidInput,
        'This conversation is too long to send. Start a new conversation '
        'or use guided triage.',
      );
    }
  }

  static AiException _mapFunctionsException(FirebaseFunctionsException e) {
    final details = e.details;
    final detailCode = details is Map ? details['code']?.toString() : null;
    return switch (e.code) {
      'unauthenticated' => const AiException(
        AiFailureKind.unauthenticated,
        'Sign in to use live AI — it runs through your account so usage '
        'can be rate-limited and audited.',
      ),
      'failed-precondition' when detailCode == 'consent-required' =>
        const AiException(
          AiFailureKind.consentRequired,
          'AI processing is not consented to (or is turned off in your '
          'profile), so nothing was sent.',
        ),
      'invalid-argument' => const AiException(
        AiFailureKind.invalidInput,
        'That message could not be sent (it may be too long). '
        'Please shorten it and try again.',
      ),
      'resource-exhausted' => const AiException(
        AiFailureKind.rateLimited,
        'Live AI rate limit reached. Please wait a bit, or use guided '
        'triage meanwhile.',
      ),
      // 'unimplemented' (server secret unset / function not deployed),
      // 'not-found', 'unavailable', 'internal', 'deadline-exceeded', …
      _ => const AiUnavailableException(),
    };
  }
}
