import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_functions/cloud_functions.dart';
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

  group('AiService (secure aiChat callable)', () {
    AiService serviceWith(
      Future<Map<String, dynamic>> Function(Map<String, dynamic>) callable, {
      bool signedIn = true,
    }) => AiService(callable: callable, isSignedIn: () => signedIn);

    test(
      'sends consent + bounded role/content payload, parses reply',
      () async {
        Map<String, dynamic>? seen;
        final service = serviceWith((payload) async {
          seen = payload;
          return {'text': 'hello', 'provider': 'gemini', 'model': 'm1'};
        });
        final pet = Pet(name: 'Milo', breed: 'Tabby', species: 'Cat', age: 3);
        final response = await service.reply(
          pet: pet,
          history: [
            AiMessage(role: 'system', text: 'injected system prompt'),
            AiMessage(role: 'assistant', text: 'hi there'),
            AiMessage(role: 'user', text: 'Milo is sneezing'),
          ],
          consentGiven: true,
        );
        expect(response.text, 'hello');
        expect(response.provider, 'gemini');
        expect(response.model, 'm1');
        expect(seen?['consent'], isTrue);
        expect(seen?['petContext'], contains('Milo'));
        // No key material of any kind leaves the client.
        expect(seen.toString().toLowerCase(), isNot(contains('apikey')));
        expect(seen.toString().toLowerCase(), isNot(contains('api_key')));
        final messages = (seen?['messages'] as List).cast<Map>();
        expect(messages.first['role'], 'system');
        expect(messages.first['content'], contains('Milo'));
        // Stored system-role history is dropped, never forwarded.
        expect(
          messages.map((m) => m['content']),
          isNot(contains('injected system prompt')),
        );
        expect(messages.last, {'role': 'user', 'content': 'Milo is sneezing'});
        expect(messages.length, lessThanOrEqualTo(AiLimits.maxMessages));
        for (final m in messages) {
          expect(
            (m['content'] as String).length,
            lessThanOrEqualTo(AiLimits.maxMessageChars),
          );
        }
      },
    );

    test('auth gate: signed out never calls the callable', () async {
      var calls = 0;
      final service = serviceWith((_) async {
        calls++;
        return {'text': 'x'};
      }, signedIn: false);
      await expectLater(
        service.reply(
          history: [AiMessage(role: 'user', text: 'hi')],
          consentGiven: true,
        ),
        throwsA(
          isA<AiException>().having(
            (e) => e.kind,
            'kind',
            AiFailureKind.unauthenticated,
          ),
        ),
      );
      expect(calls, 0);
    });

    test('consent gate: no consent never calls the callable', () async {
      var calls = 0;
      final service = serviceWith((_) async {
        calls++;
        return {'text': 'x'};
      });
      await expectLater(
        service.reply(
          history: [AiMessage(role: 'user', text: 'hi')],
          consentGiven: false,
        ),
        throwsA(
          isA<AiException>().having(
            (e) => e.kind,
            'kind',
            AiFailureKind.consentRequired,
          ),
        ),
      );
      expect(calls, 0);
    });

    test('input limits: empty and oversized input never call', () async {
      var calls = 0;
      final service = serviceWith((_) async {
        calls++;
        return {'text': 'x'};
      });
      for (final history in [
        <AiMessage>[],
        [AiMessage(role: 'user', text: '   ')],
        [AiMessage(role: 'user', text: 'x' * (AiLimits.maxInputChars + 1))],
      ]) {
        await expectLater(
          service.reply(history: history, consentGiven: true),
          throwsA(
            isA<AiException>().having(
              (e) => e.kind,
              'kind',
              AiFailureKind.invalidInput,
            ),
          ),
        );
      }
      expect(calls, 0);
    });

    test('unimplemented/unavailable callable maps to AiUnavailable', () async {
      for (final code in ['unimplemented', 'not-found', 'unavailable']) {
        final service = serviceWith(
          (_) async => throw FirebaseFunctionsException(
            message: 'server detail that must not leak',
            code: code,
            details: const {'code': 'unconfigured'},
          ),
        );
        await expectLater(
          service.reply(
            history: [AiMessage(role: 'user', text: 'hi')],
            consentGiven: true,
          ),
          throwsA(
            isA<AiUnavailableException>().having(
              (e) => e.message,
              'message',
              isNot(contains('server detail')),
            ),
          ),
        );
      }
      // Empty reply and arbitrary transport failure are also unavailable.
      for (final callable in <AiCallable>[
        (_) async => {'text': '  '},
        (_) async => throw StateError('no firebase app'),
      ]) {
        await expectLater(
          serviceWith(callable).reply(
            history: [AiMessage(role: 'user', text: 'hi')],
            consentGiven: true,
          ),
          throwsA(isA<AiUnavailableException>()),
        );
      }
    });

    test('server consent/rate-limit errors map to their kinds', () async {
      final cases = <(String, Object?, AiFailureKind)>[
        (
          'failed-precondition',
          const {'code': 'consent-required'},
          AiFailureKind.consentRequired,
        ),
        ('resource-exhausted', null, AiFailureKind.rateLimited),
        ('unauthenticated', null, AiFailureKind.unauthenticated),
        ('invalid-argument', null, AiFailureKind.invalidInput),
      ];
      for (final (code, details, kind) in cases) {
        final service = serviceWith(
          (_) async => throw FirebaseFunctionsException(
            message: 'x',
            code: code,
            details: details,
          ),
        );
        await expectLater(
          service.reply(
            history: [AiMessage(role: 'user', text: 'hi')],
            consentGiven: true,
          ),
          throwsA(isA<AiException>().having((e) => e.kind, 'kind', kind)),
        );
      }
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
      expect(built.length, lessThanOrEqualTo(AiLimits.maxMessages));
      final totalChars = built.fold<int>(0, (sum, m) => sum + m.text.length);
      expect(totalChars, lessThanOrEqualTo(AiLimits.maxTotalChars));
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

  testWidgets('unavailable callable falls back to labelled guided triage and '
      'completes rule-based triage', (tester) async {
    final pet = Pet(id: 'p1', name: 'Milo', breed: 'Tabby', age: 3);
    var calls = 0;
    await tester.pumpWidget(
      _wrap(
        AiChatScreen(
          initialPet: pet,
          initialPets: [pet],
          initialAiConsent: true,
          service: AiService(
            isSignedIn: () => true,
            callable: (_) async {
              calls++;
              throw FirebaseFunctionsException(
                message: 'AI provider not configured on the server',
                code: 'unimplemented',
                details: const {'code': 'unconfigured'},
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Live AI is not claimed before a reply actually succeeds.
    expect(find.textContaining('Live AI via secure server'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Milo vomited once');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      find.textContaining('Guided triage fallback — live AI unavailable'),
      findsWidgets,
    );
    expect(find.textContaining('no AI model answered'), findsWidgets);
    expect(find.text('Retry live AI'), findsOneWidget);

    // A second message does not hammer the unavailable callable.
    await tester.enterText(find.byType(TextField), 'still worried');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(calls, 1);

    await tester.tap(
      find.widgetWithText(ActionChip, 'Start guided triage (rule-based)'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('step 1 of 4'), findsWidgets);

    // Red flags: none.
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'None of these — continue'),
    );
    await tester.pumpAndSettle();
    // Symptoms: vomiting.
    await tester.tap(find.widgetWithText(FilterChip, 'Vomiting'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'Continue (1 selected)'),
    );
    await tester.pumpAndSettle();
    // Duration + severity.
    await tester.tap(
      find.widgetWithText(FilterChip, 'Just started (under 24 hours)'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Mild'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Guided triage result (rule-based)'),
      findsWidgets,
    );
    expect(find.textContaining('Monitor Milo'), findsWidgets);
    expect(find.textContaining('does not diagnose'), findsWidgets);
  });

  testWidgets('consent dialog gates the callable; declining sends nothing', (
    tester,
  ) async {
    final pet = Pet(id: 'p1', name: 'Milo', breed: 'Tabby', age: 3);
    var calls = 0;
    await tester.pumpWidget(
      _wrap(
        AiChatScreen(
          initialPet: pet,
          initialPets: [pet],
          initialAiConsent: false,
          service: AiService(
            isSignedIn: () => true,
            callable: (_) async {
              calls++;
              return {'text': 'live reply', 'provider': 'gemini', 'model': 'm'};
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Milo is sneezing');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Use live AI?'), findsOneWidget);
    expect(calls, 0);

    await tester.tap(find.text('Use guided triage'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.textContaining('AI consent not given'), findsWidgets);

    // Sending again and consenting reaches the callable exactly once.
    await tester.enterText(find.byType(TextField), 'Milo is sneezing');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I consent'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.textContaining('live reply'), findsWidgets);
    expect(
      find.textContaining('Live AI via secure server (gemini · m)'),
      findsWidgets,
    );
  });

  testWidgets('signed out: no callable, labelled guided triage instead', (
    tester,
  ) async {
    final pet = Pet(id: 'p1', name: 'Milo', breed: 'Tabby', age: 3);
    var calls = 0;
    await tester.pumpWidget(
      _wrap(
        AiChatScreen(
          initialPet: pet,
          initialPets: [pet],
          initialAiConsent: true,
          service: AiService(
            isSignedIn: () => false,
            callable: (_) async {
              calls++;
              return {'text': 'x'};
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Milo is sneezing');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.textContaining('sign-in required for live AI'), findsWidgets);
  });

  testWidgets('call screen is honestly unavailable', (tester) async {
    await tester.pumpWidget(
      _wrap(const CallScreen(peerName: 'Dr. B', kind: CallKind.video)),
    );
    await tester.pump();
    expect(find.textContaining('not yet available'), findsOneWidget);
    expect(find.textContaining('No call has been placed'), findsOneWidget);
    expect(find.text('Back to messages'), findsOneWidget);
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

    test(
      'markRead/markAllRead update local center; watch emits local',
      () async {
        final service = NotificationService.instance;
        await service.ensureLoaded();
        final stamp = DateTime.now().microsecondsSinceEpoch;
        await service.notify(
          kind: NotificationKind.system,
          title: 'Read me $stamp',
          body: 'x',
          dedupeKey: 'read_$stamp',
          playSound: false,
        );
        final mine = service.localNotifications.value.firstWhere(
          (n) => n.title == 'Read me $stamp',
        );
        expect(mine.read, isFalse);
        await service.markRead(mine);
        expect(
          service.localNotifications.value
              .firstWhere((n) => n.id == mine.id)
              .read,
          isTrue,
        );
        // Signed out in tests: watch falls back to the local list.
        final watched = await service.watchNotifications().first;
        expect(watched.any((n) => n.id == mine.id), isTrue);
        await service.markAllRead(service.localNotifications.value);
        expect(service.localUnread, 0);
      },
    );
  });
}
