import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/ai_chat_screen.dart';
import 'package:vet_aware_ai/screens/call_screen.dart';
import 'package:vet_aware_ai/services/ai_provider.dart';
import 'package:vet_aware_ai/services/messaging_repository.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/notification_service.dart';
import 'package:vet_aware_ai/services/report_pdf.dart';
import 'package:vet_aware_ai/services/report_workflow.dart';
import 'package:vet_aware_ai/services/sound_service.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

Widget _wrap(Widget child) =>
    MaterialApp(theme: AppTheme.lightTheme, home: child);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AiService', () {
    test('unconfigured when no keys are supplied', () {
      final service = AiService.withHttpPost(
        (url, {headers, body}) async => http.Response('{}', 200),
        configs: const [
          AiProviderConfig(kind: AiProviderKind.gemini, model: 'm'),
          AiProviderConfig(kind: AiProviderKind.ollama, model: 'm'),
        ],
      );
      expect(service.isConfigured, isFalse);
      expect(
        () => service.reply(
          history: [AiMessage(role: 'user', text: 'hi')],
        ),
        throwsA(isA<AiUnconfiguredException>()),
      );
    });

    test('falls back to next provider and retries 429 with backoff', () async {
      var geminiCalls = 0;
      final service = AiService(
        providers: [
          _FakeProvider(AiProviderKind.gemini, () async {
            geminiCalls++;
            throw const AiProviderException(
              AiProviderKind.gemini,
              'Rate limited by provider.',
              statusCode: 429,
              retryable: true,
            );
          }),
          _FakeProvider(
            AiProviderKind.openRouter,
            () async => const AiResponse(
              text: 'fallback answer',
              provider: AiProviderKind.openRouter,
              model: 'm',
            ),
          ),
        ],
        minInterval: Duration.zero,
        sleep: (_) async {},
      );
      final response = await service.reply(
        history: [AiMessage(role: 'user', text: 'hi')],
      );
      expect(response.text, 'fallback answer');
      expect(geminiCalls, 3); // initial + 2 retries, then fallback
    });

    test('context is token-bounded and includes compact pet summary', () {
      final pet = Pet(name: 'Milo', breed: 'Tabby', species: 'Cat', age: 3);
      final history = [
        for (var i = 0; i < 40; i++)
          AiMessage(role: 'user', text: 'message $i ${'x' * 500}'),
      ];
      final built = AiContextBuilder.build(pet: pet, history: history);
      expect(built.first.role, 'system');
      expect(built.first.text, contains('Milo'));
      expect(built.length, lessThanOrEqualTo(13));
      final totalChars = built.fold<int>(0, (sum, m) => sum + m.text.length);
      expect(totalChars, lessThan(9000));
    });

    test('gemini request uses header key, never a hardcoded one', () async {
      Uri? seenUrl;
      Map<String, String>? seenHeaders;
      final service = AiService.withHttpPost(
        (url, {headers, body}) async {
          seenUrl = url;
          seenHeaders = headers;
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'hello'},
                    ],
                  },
                },
              ],
            }),
            200,
          );
        },
        configs: const [
          AiProviderConfig(
            kind: AiProviderKind.gemini,
            apiKey: 'test-key',
            model: 'gemini-test',
          ),
        ],
      );
      final response = await service.reply(
        history: [AiMessage(role: 'user', text: 'hi')],
      );
      expect(response.text, 'hello');
      expect(seenUrl.toString(), contains('gemini-test:generateContent'));
      expect(seenUrl.toString(), isNot(contains('test-key')));
      expect(seenHeaders?['x-goog-api-key'], 'test-key');
    });
  });

  group('ReportPdf', () {
    test('produces a valid-looking multi-page PDF', () {
      final bytes = ReportPdf.build(
        title: 'Care report (Milo)',
        body: List.filled(120, 'A line of guidance for Milo.').join('\n'),
      );
      final text = latin1.decode(bytes);
      expect(text, startsWith('%PDF-1.4'));
      expect(text, contains('/Type /Catalog'));
      expect(text, contains('%%EOF'));
      expect(text, contains(r'Care report \(Milo\)'));
    });
  });

  group('MessagingRepository', () {
    test('conversation id is deterministic for both participants', () {
      expect(
        MessagingRepository.conversationIdFor('b', 'a'),
        MessagingRepository.conversationIdFor('a', 'b'),
      );
    });

    test('conversation model exposes unread/mute/typing for me', () {
      final conversation = ChatConversation.fromMap('a_b', {
        'participants': ['a', 'b'],
        'participantNames': {'a': 'Me', 'b': 'Dr. B'},
        'unreadCounts': {'a': 2, 'b': 0},
        'typing': {'a': false, 'b': true},
        'mutedBy': ['a'],
        'lastMessage': 'hello',
      });
      expect(conversation.otherName('a'), 'Dr. B');
      expect(conversation.unreadFor('a'), 2);
      expect(conversation.isMutedFor('a'), isTrue);
      expect(conversation.otherIsTyping('a'), isTrue);
    });
  });

  testWidgets('unconfigured AI chat is labelled guided triage and '
      'completes rule-based triage', (tester) async {
    final pet = Pet(id: 'p1', name: 'Milo', breed: 'Tabby', age: 3);
    await tester.pumpWidget(
      _wrap(
        AiChatScreen(
          initialPet: pet,
          initialPets: [pet],
          service: AiService(providers: const []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('guided triage (AI provider not configured)'),
      findsWidgets,
    );

    await tester.tap(
      find.widgetWithText(ActionChip, 'Start guided triage (rule-based)'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('step 1 of 4'), findsWidgets);

    // Red flags: none.
    await tester.tap(find.widgetWithText(ElevatedButton, 'None of these — continue'));
    await tester.pumpAndSettle();
    // Symptoms: vomiting.
    await tester.tap(find.widgetWithText(FilterChip, 'Vomiting'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue (1 selected)'));
    await tester.pumpAndSettle();
    // Duration + severity.
    await tester.tap(
      find.widgetWithText(FilterChip, 'Just started (under 24 hours)'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Mild'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Monitor Milo'), findsWidgets);
    expect(find.textContaining('does not diagnose'), findsWidgets);
  });

  testWidgets('call screen is honestly labelled and controls work', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const CallScreen(peerName: 'Dr. B', kind: CallKind.video)),
    );
    await tester.pump();
    expect(find.textContaining('signaling not configured'), findsOneWidget);
    await tester.tap(find.text('Mute'));
    await tester.pump();
    expect(find.text('You are muted'), findsOneWidget);
    await tester.tap(find.text('Video off'));
    await tester.pump();
    expect(find.textContaining('Audio preview'), findsOneWidget);
  });

  group('Report workflow', () {
    test('status chain Draft→…→Closed with role-gated actions', () {
      expect(ReportStatus.draft.next, contains(ReportStatus.sent));
      expect(ReportStatus.sent.canTransitionTo(ReportStatus.viewed), isTrue);
      expect(
        ReportStatus.sent.canTransitionTo(ReportStatus.completed),
        isFalse,
      );
      expect(ReportStatus.closed.next, isEmpty);

      SharedReport report(ReportStatus status) => SharedReport(
        id: 'r1',
        ownerUid: 'owner',
        doctorUid: 'doctor',
        title: 'Report',
        status: status,
      );
      // Owner sends/closes, never doctor actions.
      expect(
        report(ReportStatus.draft).actionsFor('owner'),
        contains(ReportStatus.sent),
      );
      expect(
        report(ReportStatus.sent).actionsFor('owner'),
        isNot(contains(ReportStatus.viewed)),
      );
      // Doctor views/accepts/reviews/completes, never sends.
      expect(
        report(ReportStatus.sent).actionsFor('doctor'),
        contains(ReportStatus.viewed),
      );
      expect(
        report(ReportStatus.inReview).actionsFor('doctor'),
        contains(ReportStatus.completed),
      );
      expect(report(ReportStatus.draft).actionsFor('doctor'), isEmpty);
      expect(report(ReportStatus.sent).actionsFor('stranger'), isEmpty);
    });
  });

  group('NotificationService', () {
    test('quiet hours overnight window', () {
      const quiet = QuietHours(enabled: true, startHour: 22, endHour: 7);
      expect(quiet.contains(DateTime(2026, 1, 1, 23)), isTrue);
      expect(quiet.contains(DateTime(2026, 1, 1, 3)), isTrue);
      expect(quiet.contains(DateTime(2026, 1, 1, 12)), isFalse);
      expect(
        const QuietHours(
          enabled: false,
          startHour: 22,
          endHour: 7,
        ).contains(DateTime(2026, 1, 1, 23)),
        isFalse,
      );
    });

    test('dedupe by message ID, mute and quiet hours silence sound', () async {
      final service = NotificationService.instance;
      await service.ensureLoaded();
      await service.setQuietHours(const QuietHours(enabled: false));
      AppPreferences.notificationsEnabled.value = true;
      AppPreferences.soundMuted.value = false;
      final sounds = <SoundEvent>[];
      SoundService.debugListener = sounds.add;
      addTearDown(() => SoundService.debugListener = null);
      final stamp = DateTime.now().microsecondsSinceEpoch;

      // First delivery sounds; same message ID never repeats.
      expect(
        await service.notify(
          kind: NotificationKind.message,
          title: 'New message',
          body: 'hi',
          dedupeKey: 'msg_test_$stamp',
        ),
        isTrue,
      );
      expect(
        await service.notify(
          kind: NotificationKind.message,
          title: 'New message',
          body: 'hi',
          dedupeKey: 'msg_test_$stamp',
        ),
        isFalse,
      );
      expect(sounds.where((e) => e == SoundEvent.message).length, 1);

      // Per-chat mute: recorded, silent.
      sounds.clear();
      expect(
        await service.notify(
          kind: NotificationKind.message,
          title: 'Muted chat',
          body: 'hi',
          dedupeKey: 'msg_muted_$stamp',
          chatMuted: true,
        ),
        isTrue,
      );
      expect(sounds, isEmpty);

      // Quiet hours covering now: recorded, silent.
      final now = DateTime.now();
      await service.setQuietHours(
        QuietHours(
          enabled: true,
          startHour: now.hour,
          endHour: (now.hour + 2) % 24,
        ),
      );
      expect(
        await service.notify(
          kind: NotificationKind.aiReply,
          title: 'AI replied',
          body: 'hi',
          dedupeKey: 'ai_quiet_$stamp',
        ),
        isTrue,
      );
      expect(sounds, isEmpty);
      await service.setQuietHours(const QuietHours(enabled: false));
    });
  });
}

class _FakeProvider implements AiProvider {
  @override
  final AiProviderConfig config;
  final Future<AiResponse> Function() _respond;
  _FakeProvider(AiProviderKind kind, this._respond)
    : config = AiProviderConfig(kind: kind, apiKey: 'k', model: 'm');

  @override
  bool get isConfigured => true;

  @override
  Future<AiResponse> complete(List<AiMessage> messages) => _respond();
}
