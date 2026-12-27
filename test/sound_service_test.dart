import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/sound_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final played = <(SoundEvent, double)>[];
  var now = DateTime(2026, 1, 1, 12);

  setUp(() {
    played.clear();
    now = DateTime(2026, 1, 1, 12); // midday: outside default quiet hours
    AppPreferences.clearSessionLocalState();
    AppPreferences.hapticsEnabled.value = false;
    SoundService.debugReset();
    SoundService.debugListener = null;
    SoundService.debugPlayerOverride = (event, volume) async {
      played.add((event, volume));
    };
    SoundService.debugMutedCategories = {};
    SoundService.debugQuietHours = const SoundQuietHours();
    SoundService.debugNow = () => now;
  });

  tearDown(() {
    SoundService.debugPlayerOverride = null;
    SoundService.debugMutedCategories = null;
    SoundService.debugQuietHours = null;
    SoundService.debugNow = null;
    SoundService.debugReset();
    AppPreferences.clearSessionLocalState();
  });

  void advance(Duration d) => now = now.add(d);

  group('event -> wav mapping', () {
    test('every event has a distinct bundled wav that exists', () async {
      final assets = SoundEvent.values.map((e) => e.asset).toSet();
      expect(assets.length, SoundEvent.values.length);
      for (final event in SoundEvent.values) {
        expect(event.asset, startsWith('assets/sounds/'));
        expect(event.asset, endsWith('.wav'));
        expect(event.assetSourcePath, 'sounds/${event.asset.split('/').last}');
        final file = File(event.asset);
        expect(file.existsSync(), isTrue, reason: event.asset);
        // Valid WAV header and non-trivial length.
        final bytes = await rootBundle.load(event.asset);
        expect(bytes.lengthInBytes, greaterThan(1000), reason: event.asset);
        final header = String.fromCharCodes(bytes.buffer.asUint8List(0, 4));
        expect(header, 'RIFF', reason: event.asset);
      }
    });

    test('required events map to their own distinct sounds', () {
      expect(SoundEvent.message.asset, 'assets/sounds/message.wav');
      expect(SoundEvent.doctorReply.asset, 'assets/sounds/doctor_reply.wav');
      expect(SoundEvent.aiResponse.asset, 'assets/sounds/ai_response.wav');
      expect(
        SoundEvent.reportReceived.asset,
        'assets/sounds/report_received.wav',
      );
      expect(SoundEvent.reportSent.asset, 'assets/sounds/report_sent.wav');
      expect(
        SoundEvent.appointmentRequest.asset,
        'assets/sounds/appointment_request.wav',
      );
      expect(
        SoundEvent.appointmentConfirmed.asset,
        'assets/sounds/appointment_confirmed.wav',
      );
      expect(SoundEvent.productAdded.asset, 'assets/sounds/product_added.wav');
      expect(SoundEvent.payment.asset, 'assets/sounds/payment.wav');
      expect(SoundEvent.success.asset, 'assets/sounds/success.wav');
      expect(SoundEvent.error.asset, 'assets/sounds/error.wav');
      expect(SoundEvent.tap.asset, 'assets/sounds/tap.wav');
      expect(SoundEvent.pop.asset, 'assets/sounds/pop.wav');
      // Request vs confirm and product-added vs order must not collide.
      expect(
        SoundEvent.appointmentRequest.asset,
        isNot(SoundEvent.appointmentConfirmed.asset),
      );
      expect(SoundEvent.productAdded.asset, isNot(SoundEvent.order.asset));
    });

    test('categories line up with notification mute categories', () {
      expect(SoundEvent.message.category, SoundCategory.messages);
      expect(SoundEvent.doctorReply.category, SoundCategory.messages);
      expect(SoundEvent.aiResponse.category, SoundCategory.ai);
      expect(SoundEvent.reportSent.category, SoundCategory.reports);
      expect(SoundEvent.reportReceived.category, SoundCategory.reports);
      expect(
        SoundEvent.appointmentRequest.category,
        SoundCategory.appointments,
      );
      expect(
        SoundEvent.appointmentConfirmed.category,
        SoundCategory.appointments,
      );
      expect(SoundEvent.productAdded.category, SoundCategory.orders);
      expect(SoundEvent.payment.category, SoundCategory.orders);
      expect(SoundEvent.tap.category, SoundCategory.ui);
      expect(SoundEvent.pop.category, SoundCategory.ui);
    });
  });

  group('mute / volume / profile gates', () {
    test('plays at slider volume scaled by profile', () async {
      AppPreferences.soundVolume.value = 0.8;
      AppPreferences.soundProfile.value = SoundProfile.playful;
      expect(await SoundService.play(SoundEvent.message), isTrue);
      expect(played, [(SoundEvent.message, 0.8)]);

      advance(const Duration(seconds: 1));
      AppPreferences.soundProfile.value = SoundProfile.soft;
      expect(await SoundService.play(SoundEvent.message), isTrue);
      expect(played.last.$2, closeTo(0.6, 1e-9)); // 0.8 * 0.75
    });

    test('global mute and zero volume dispatch nothing', () async {
      AppPreferences.soundMuted.value = true;
      expect(await SoundService.play(SoundEvent.message), isFalse);
      AppPreferences.soundMuted.value = false;
      AppPreferences.soundVolume.value = 0;
      expect(await SoundService.play(SoundEvent.success), isFalse);
      expect(played, isEmpty);
    });

    test('silent profile plays nothing; minimal keeps outcomes only', () async {
      AppPreferences.soundProfile.value = SoundProfile.silent;
      expect(await SoundService.play(SoundEvent.success), isFalse);
      expect(await SoundService.play(SoundEvent.doctorReply), isFalse);

      AppPreferences.soundProfile.value = SoundProfile.minimal;
      expect(await SoundService.tap(), isFalse);
      expect(await SoundService.play(SoundEvent.message), isFalse);
      expect(await SoundService.success(), isTrue);
      expect(await SoundService.error(), isTrue);
      expect(played.map((p) => p.$1), [SoundEvent.success, SoundEvent.error]);
    });

    test('per-category mute suppresses only that category', () async {
      SoundService.debugMutedCategories = {SoundCategory.messages};
      expect(await SoundService.play(SoundEvent.message), isFalse);
      expect(await SoundService.play(SoundEvent.doctorReply), isFalse);
      expect(await SoundService.play(SoundEvent.aiResponse), isTrue);
      expect(await SoundService.tap(), isTrue); // UI sounds unaffected
      expect(played.map((p) => p.$1), [SoundEvent.aiResponse, SoundEvent.tap]);
    });

    test('quiet hours suppress notification sounds, not UI feedback', () async {
      SoundService.debugQuietHours = const SoundQuietHours(
        enabled: true,
        startHour: 22,
        endHour: 7,
      );
      now = DateTime(2026, 1, 1, 23, 30);
      expect(await SoundService.play(SoundEvent.doctorReply), isFalse);
      expect(await SoundService.play(SoundEvent.payment), isFalse);
      expect(await SoundService.tap(), isTrue);
      expect(await SoundService.success(), isTrue);

      now = DateTime(2026, 1, 2, 12); // outside the window again
      expect(await SoundService.play(SoundEvent.doctorReply), isTrue);
    });

    test('quiet-hours parsing matches the persisted format', () {
      final quiet = SoundQuietHours.parse('1:22:7');
      expect(quiet.enabled, isTrue);
      expect(quiet.contains(DateTime(2026, 1, 1, 23)), isTrue);
      expect(quiet.contains(DateTime(2026, 1, 1, 3)), isTrue);
      expect(quiet.contains(DateTime(2026, 1, 1, 12)), isFalse);
      expect(SoundQuietHours.parse('0:22:7').enabled, isFalse);
      expect(SoundQuietHours.parse(null).enabled, isFalse);
      expect(SoundQuietHours.parse('junk').enabled, isFalse);
    });
  });

  group('throttle and dedupe', () {
    test('same event is throttled, then allowed after the window', () async {
      expect(await SoundService.play(SoundEvent.message), isTrue);
      expect(await SoundService.play(SoundEvent.message), isFalse);
      advance(SoundService.throttle - const Duration(milliseconds: 1));
      expect(await SoundService.play(SoundEvent.message), isFalse);
      advance(const Duration(milliseconds: 2));
      expect(await SoundService.play(SoundEvent.message), isTrue);
      // A different event is not throttled by the first.
      expect(await SoundService.play(SoundEvent.doctorReply), isTrue);
      expect(played.length, 3);
    });

    test('dedupe key suppresses repeats of the same logical event', () async {
      expect(
        await SoundService.play(SoundEvent.message, dedupeKey: 'msg_1'),
        isTrue,
      );
      advance(const Duration(seconds: 5)); // past throttle, within dedupe
      expect(
        await SoundService.play(SoundEvent.message, dedupeKey: 'msg_1'),
        isFalse,
      );
      expect(
        await SoundService.play(SoundEvent.message, dedupeKey: 'msg_2'),
        isTrue,
      );
      advance(SoundService.dedupeWindow + const Duration(seconds: 1));
      expect(
        await SoundService.play(SoundEvent.message, dedupeKey: 'msg_1'),
        isTrue,
      );
      expect(played.length, 3);
    });
  });

  group('preview', () {
    test(
      'preview bypasses profile/category/quiet but not global mute',
      () async {
        AppPreferences.soundProfile.value = SoundProfile.minimal;
        SoundService.debugMutedCategories = {SoundCategory.messages};
        SoundService.debugQuietHours = const SoundQuietHours(
          enabled: true,
          startHour: 0,
          endHour: 23,
        );
        expect(await SoundService.preview(SoundEvent.message), isTrue);
        expect(played.single.$1, SoundEvent.message);

        AppPreferences.soundMuted.value = true;
        expect(await SoundService.preview(SoundEvent.message), isFalse);
        AppPreferences.soundMuted.value = false;
        AppPreferences.soundVolume.value = 0;
        expect(await SoundService.preview(SoundEvent.message), isFalse);
        expect(played.length, 1);
      },
    );

    test('preview under silent profile uses raw slider volume', () async {
      AppPreferences.soundProfile.value = SoundProfile.silent;
      AppPreferences.soundVolume.value = 0.5;
      expect(await SoundService.preview(SoundEvent.success), isTrue);
      expect(played.single.$2, 0.5);
    });
  });
}
