import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/pet.dart';

/// AI provider abstraction for VetAware AI.
///
/// Keys are supplied ONLY via `--dart-define` at build/run time, e.g.
///   flutter run --dart-define=GEMINI_API_KEY=... \
///               --dart-define=OPENROUTER_API_KEY=... \
///               --dart-define=HUGGINGFACE_API_KEY=... \
///               --dart-define=OLLAMA_BASE_URL=http://localhost:11434
/// Keys are never hardcoded and never persisted. With no key/base URL the
/// service reports [AiService.isConfigured] == false and the UI falls back
/// to the clearly-labelled rule-based guided triage.
///
/// Optional defines: AI_PROVIDER_ORDER (comma list, e.g. "gemini,ollama"),
/// GEMINI_MODEL, OPENROUTER_MODEL, HUGGINGFACE_MODEL, OLLAMA_MODEL.
///
/// NOTE: shipping provider keys in a client app exposes them to anyone with
/// the binary. For production, route calls through your own backend proxy
/// and keep keys server-side; this layer is the client-side integration.

enum AiProviderKind { gemini, openRouter, huggingFace, ollama }

extension AiProviderKindLabel on AiProviderKind {
  String get label => switch (this) {
    AiProviderKind.gemini => 'Gemini',
    AiProviderKind.openRouter => 'OpenRouter',
    AiProviderKind.huggingFace => 'Hugging Face',
    AiProviderKind.ollama => 'Ollama (local)',
  };
  String get defineName => switch (this) {
    AiProviderKind.gemini => 'GEMINI_API_KEY',
    AiProviderKind.openRouter => 'OPENROUTER_API_KEY',
    AiProviderKind.huggingFace => 'HUGGINGFACE_API_KEY',
    AiProviderKind.ollama => 'OLLAMA_BASE_URL',
  };
}

class AiMessage {
  final String role; // 'user' | 'assistant' | 'system'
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

class AiResponse {
  final String text;
  final AiProviderKind provider;
  final String model;
  const AiResponse({
    required this.text,
    required this.provider,
    required this.model,
  });
}

class AiUnconfiguredException implements Exception {
  final String message;
  const AiUnconfiguredException([
    this.message =
        'No AI provider is configured. Pass a key with --dart-define '
        '(GEMINI_API_KEY, OPENROUTER_API_KEY, HUGGINGFACE_API_KEY) or '
        'OLLAMA_BASE_URL.',
  ]);
  @override
  String toString() => message;
}

class AiProviderException implements Exception {
  final AiProviderKind provider;
  final String message;
  final int? statusCode;
  final bool retryable;
  const AiProviderException(
    this.provider,
    this.message, {
    this.statusCode,
    this.retryable = false,
  });
  @override
  String toString() => '${provider.label}: $message';
}

class AiProviderConfig {
  final AiProviderKind kind;
  final String apiKey;
  final String baseUrl;
  final String model;
  const AiProviderConfig({
    required this.kind,
    this.apiKey = '',
    this.baseUrl = '',
    required this.model,
  });

  bool get isConfigured => kind == AiProviderKind.ollama
      ? baseUrl.trim().isNotEmpty
      : apiKey.trim().isNotEmpty;

  /// Reads configuration from --dart-define values only.
  static List<AiProviderConfig> fromEnvironment() {
    const order = String.fromEnvironment('AI_PROVIDER_ORDER');
    final all = <AiProviderKind, AiProviderConfig>{
      AiProviderKind.gemini: const AiProviderConfig(
        kind: AiProviderKind.gemini,
        apiKey: String.fromEnvironment('GEMINI_API_KEY'),
        model: String.fromEnvironment(
          'GEMINI_MODEL',
          defaultValue: 'gemini-2.0-flash',
        ),
      ),
      AiProviderKind.openRouter: const AiProviderConfig(
        kind: AiProviderKind.openRouter,
        apiKey: String.fromEnvironment('OPENROUTER_API_KEY'),
        model: String.fromEnvironment(
          'OPENROUTER_MODEL',
          defaultValue: 'openai/gpt-4o-mini',
        ),
      ),
      AiProviderKind.huggingFace: const AiProviderConfig(
        kind: AiProviderKind.huggingFace,
        apiKey: String.fromEnvironment('HUGGINGFACE_API_KEY'),
        model: String.fromEnvironment(
          'HUGGINGFACE_MODEL',
          defaultValue: 'meta-llama/Llama-3.1-8B-Instruct',
        ),
      ),
      AiProviderKind.ollama: const AiProviderConfig(
        kind: AiProviderKind.ollama,
        baseUrl: String.fromEnvironment('OLLAMA_BASE_URL'),
        model: String.fromEnvironment('OLLAMA_MODEL', defaultValue: 'llama3.1'),
      ),
    };
    if (order.trim().isEmpty) return all.values.toList();
    final result = <AiProviderConfig>[];
    for (final name in order.split(',')) {
      final kind = AiProviderKind.values.where(
        (k) => k.name.toLowerCase() == name.trim().toLowerCase(),
      );
      if (kind.isNotEmpty) result.add(all[kind.first]!);
    }
    // Any provider not named in the order still joins the fallback chain.
    for (final config in all.values) {
      if (!result.contains(config)) result.add(config);
    }
    return result;
  }
}

/// Token-efficient context: compact pet summary + bounded recent history.
class AiContextBuilder {
  AiContextBuilder._();

  static const int maxHistoryMessages = 12;
  static const int maxHistoryChars = 6000;
  static const int maxMessageChars = 1500;

  static const String systemPrompt =
      'You are VetAware AI, a pet-care assistant. You give general '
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
  static List<AiMessage> build({Pet? pet, required List<AiMessage> history}) {
    final system = [
      systemPrompt,
      if (petSummary(pet).isNotEmpty) petSummary(pet),
    ].join(' ');
    final recent = <AiMessage>[];
    var budget = maxHistoryChars;
    for (final message in history.reversed) {
      if (recent.length >= maxHistoryMessages) break;
      final clipped = _clip(message.text.trim(), maxMessageChars);
      if (clipped.isEmpty) continue;
      if (clipped.length > budget && recent.isNotEmpty) break;
      budget -= clipped.length;
      recent.add(AiMessage(role: message.role, text: clipped));
    }
    return [AiMessage(role: 'system', text: system), ...recent.reversed];
  }

  static String _clip(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max)}…';
}

/// One provider backend. Implementations throw [AiProviderException].
abstract class AiProvider {
  AiProviderConfig get config;
  bool get isConfigured => config.isConfigured;
  Future<AiResponse> complete(List<AiMessage> messages);
}

typedef AiHttpPost = Future<http.Response> Function(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
});

class _HttpAiProvider implements AiProvider {
  @override
  final AiProviderConfig config;
  final AiHttpPost _post;
  final Duration timeout = const Duration(seconds: 45);

  _HttpAiProvider(this.config, {AiHttpPost? post}) : _post = post ?? http.post;

  @override
  bool get isConfigured => config.isConfigured;

  @override
  Future<AiResponse> complete(List<AiMessage> messages) async {
    if (!isConfigured) throw const AiUnconfiguredException();
    try {
      return switch (config.kind) {
        AiProviderKind.gemini => await _gemini(messages),
        AiProviderKind.openRouter => await _openAiCompatible(
          Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
          messages,
        ),
        AiProviderKind.huggingFace => await _openAiCompatible(
          Uri.parse('https://router.huggingface.co/v1/chat/completions'),
          messages,
        ),
        AiProviderKind.ollama => await _ollama(messages),
      };
    } on AiProviderException {
      rethrow;
    } on TimeoutException {
      throw AiProviderException(
        config.kind,
        'Request timed out.',
        retryable: true,
      );
    } catch (e) {
      throw AiProviderException(
        config.kind,
        'Network error. Check your connection.',
        retryable: true,
      );
    }
  }

  Future<http.Response> _send(
    Uri url,
    Map<String, String> headers,
    Object body,
  ) => _post(url, headers: headers, body: jsonEncode(body)).timeout(timeout);

  void _checkStatus(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    final retryable = response.statusCode == 429 || response.statusCode >= 500;
    throw AiProviderException(
      config.kind,
      response.statusCode == 429
          ? 'Rate limited by provider.'
          : 'Provider returned HTTP ${response.statusCode}.',
      statusCode: response.statusCode,
      retryable: retryable,
    );
  }

  Future<AiResponse> _gemini(List<AiMessage> messages) async {
    final system = messages.where((m) => m.role == 'system').toList();
    final turns = messages.where((m) => m.role != 'system').toList();
    final response = await _send(
      Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/'
        '${config.model}:generateContent',
      ),
      {'Content-Type': 'application/json', 'x-goog-api-key': config.apiKey},
      {
        if (system.isNotEmpty)
          'systemInstruction': {
            'parts': [
              {'text': system.map((m) => m.text).join('\n')},
            ],
          },
        'contents': [
          for (final m in turns)
            {
              'role': m.role == 'assistant' ? 'model' : 'user',
              'parts': [
                {'text': m.text},
              ],
            },
        ],
        'generationConfig': {'maxOutputTokens': 800, 'temperature': 0.4},
      },
    );
    _checkStatus(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List? ?? const [];
    final parts =
        ((candidates.firstOrNull as Map?)?['content'] as Map?)?['parts']
            as List? ??
        const [];
    final text = parts
        .map((p) => (p as Map)['text']?.toString() ?? '')
        .join()
        .trim();
    if (text.isEmpty) {
      throw AiProviderException(config.kind, 'Empty response from provider.');
    }
    return AiResponse(text: text, provider: config.kind, model: config.model);
  }

  Future<AiResponse> _openAiCompatible(
    Uri url,
    List<AiMessage> messages,
  ) async {
    final response = await _send(
      url,
      {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${config.apiKey}',
      },
      {
        'model': config.model,
        'messages': [
          for (final m in messages) {'role': m.role, 'content': m.text},
        ],
        'max_tokens': 800,
        'temperature': 0.4,
      },
    );
    _checkStatus(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List? ?? const [];
    final text =
        (((choices.firstOrNull as Map?)?['message'] as Map?)?['content']
                    ?.toString() ??
                '')
            .trim();
    if (text.isEmpty) {
      throw AiProviderException(config.kind, 'Empty response from provider.');
    }
    return AiResponse(text: text, provider: config.kind, model: config.model);
  }

  Future<AiResponse> _ollama(List<AiMessage> messages) async {
    final base = config.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final response = await _send(
      Uri.parse('$base/api/chat'),
      {'Content-Type': 'application/json'},
      {
        'model': config.model,
        'stream': false,
        'messages': [
          for (final m in messages) {'role': m.role, 'content': m.text},
        ],
        'options': {'num_predict': 800, 'temperature': 0.4},
      },
    );
    _checkStatus(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final text = ((data['message'] as Map?)?['content']?.toString() ?? '')
        .trim();
    if (text.isEmpty) {
      throw AiProviderException(config.kind, 'Empty response from provider.');
    }
    return AiResponse(text: text, provider: config.kind, model: config.model);
  }
}

/// Facade: fallback chain across configured providers, per-provider
/// exponential backoff on retryable failures (429/5xx/timeout), and a
/// minimum interval between requests to stay under provider rate limits.
class AiService {
  final List<AiProvider> providers;
  final Duration minInterval;
  final int maxRetriesPerProvider;
  final Future<void> Function(Duration) _sleep;
  final Random _random;
  DateTime? _lastRequestAt;

  AiService({
    List<AiProvider>? providers,
    this.minInterval = const Duration(milliseconds: 800),
    this.maxRetriesPerProvider = 2,
    Future<void> Function(Duration)? sleep,
    Random? random,
  }) : providers =
           providers ??
           AiProviderConfig.fromEnvironment()
               .map((c) => _HttpAiProvider(c))
               .toList(),
       _sleep = sleep ?? Future.delayed,
       _random = random ?? Random();

  /// Test/custom wiring with an injectable HTTP poster.
  factory AiService.withHttpPost(
    AiHttpPost post, {
    List<AiProviderConfig>? configs,
  }) {
    return AiService(
      providers: (configs ?? AiProviderConfig.fromEnvironment())
          .map((c) => _HttpAiProvider(c, post: post))
          .toList(),
    );
  }

  List<AiProvider> get configuredProviders =>
      providers.where((p) => p.isConfigured).toList();

  bool get isConfigured => configuredProviders.isNotEmpty;

  String get statusLabel => isConfigured
      ? 'AI provider: ${configuredProviders.map((p) => p.config.kind.label).join(' → ')}'
      : 'AI provider not configured';

  Future<AiResponse> reply({Pet? pet, required List<AiMessage> history}) async {
    final chain = configuredProviders;
    if (chain.isEmpty) throw const AiUnconfiguredException();
    final messages = AiContextBuilder.build(pet: pet, history: history);
    AiProviderException? lastError;
    for (final provider in chain) {
      for (var attempt = 0; attempt <= maxRetriesPerProvider; attempt++) {
        await _respectRateLimit();
        try {
          _lastRequestAt = DateTime.now();
          return await provider.complete(messages);
        } on AiProviderException catch (e) {
          lastError = e;
          if (!e.retryable || attempt == maxRetriesPerProvider) break;
          // Exponential backoff with jitter: ~1s, ~2s, ~4s…
          final backoff = Duration(
            milliseconds: (1000 * (1 << attempt)) + _random.nextInt(400),
          );
          await _sleep(backoff);
        }
      }
      // Provider exhausted/failed — fall through to the next in the chain.
    }
    throw lastError ??
        const AiProviderException(
          AiProviderKind.gemini,
          'All configured AI providers failed.',
        );
  }

  Future<void> _respectRateLimit() async {
    final last = _lastRequestAt;
    if (last == null) return;
    final elapsed = DateTime.now().difference(last);
    if (elapsed < minInterval) await _sleep(minInterval - elapsed);
  }
}
