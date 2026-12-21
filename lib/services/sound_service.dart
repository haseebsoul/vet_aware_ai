import 'package:flutter/services.dart';

import 'app_preferences.dart';

/// UI sound + haptics, with no extra dependency.
///
/// Why not `audioplayers`? It would add a platform plugin (and web/
/// desktop surface) just for short UI ticks. Flutter's built-in
/// [SystemSound] covers click/alert and [HapticFeedback] covers the
/// tactile side, which is enough for navigation/feedback sounds and
/// respects the OS silent switch. The trade-off: [SystemSound] has no
/// per-app volume, so the volume setting is stored and applied as an
/// on/off threshold today, and the generated tones in
/// `assets/sounds/` (see `tool/generate_sounds.py`) are bundled ready
/// for a real player if richer sounds are ever wanted — each
/// [SoundEvent] already names its asset.
enum SoundProfile {
  soft('Soft', 'Gentle clicks and light haptics'),
  playful('Playful', 'Bouncier feedback on every action'),
  minimal('Minimal', 'Only success and error feedback'),
  silent('Silent', 'No sounds, haptics only if enabled');

  const SoundProfile(this.label, this.description);
  final String label;
  final String description;

  static SoundProfile fromName(String? name) => SoundProfile.values.firstWhere(
    (p) => p.name == name,
    orElse: () => SoundProfile.soft,
  );
}

enum SoundEvent {
  tap('assets/sounds/tap.wav'),
  pop('assets/sounds/pop.wav'),
  success('assets/sounds/success.wav'),
  error('assets/sounds/error.wav'),
  message('assets/sounds/message.wav'),
  chime('assets/sounds/chime.wav'),
  // Distinct original generated tone per notification event.
  doctorReply('assets/sounds/doctor_reply.wav'),
  aiResponse('assets/sounds/ai_response.wav'),
  reportSent('assets/sounds/report_sent.wav'),
  reportReceived('assets/sounds/report_received.wav'),
  appointment('assets/sounds/appointment.wav'),
  order('assets/sounds/order.wav'),
  payment('assets/sounds/payment.wav'),
  security('assets/sounds/security.wav');

  const SoundEvent(this.asset);
  final String asset;
}

class SoundService {
  SoundService._();

  /// Test seam: when set, receives events instead of platform calls.
  static void Function(SoundEvent event)? debugListener;

  static bool get _audible =>
      !AppPreferences.soundMuted.value &&
      AppPreferences.soundVolume.value > 0.01 &&
      AppPreferences.soundProfile.value != SoundProfile.silent;

  static Future<void> play(SoundEvent event) async {
    debugListener?.call(event);
    final profile = AppPreferences.soundProfile.value;
    final haptics = AppPreferences.hapticsEnabled.value;
    // Minimal keeps only outcome feedback; silent keeps none.
    final wanted = switch (profile) {
      SoundProfile.soft || SoundProfile.playful => true,
      SoundProfile.minimal => switch (event) {
        SoundEvent.success ||
        SoundEvent.error ||
        SoundEvent.security ||
        SoundEvent.doctorReply ||
        SoundEvent.reportReceived => true,
        _ => false,
      },
      SoundProfile.silent => false,
    };
    if (!wanted) return;
    if (_audible) {
      await SystemSound.play(
        event == SoundEvent.error || event == SoundEvent.chime
            ? SystemSoundType.alert
            : SystemSoundType.click,
      );
    }
    if (haptics) {
      switch (event) {
        case SoundEvent.tap:
          await HapticFeedback.selectionClick();
        case SoundEvent.pop:
          await HapticFeedback.lightImpact();
        case SoundEvent.success || SoundEvent.message || SoundEvent.chime:
          await HapticFeedback.mediumImpact();
        case SoundEvent.error || SoundEvent.security:
          await HapticFeedback.heavyImpact();
        case SoundEvent.doctorReply ||
            SoundEvent.aiResponse ||
            SoundEvent.reportSent ||
            SoundEvent.reportReceived ||
            SoundEvent.appointment ||
            SoundEvent.order ||
            SoundEvent.payment:
          await HapticFeedback.mediumImpact();
      }
    }
  }

  static Future<void> tap() => play(SoundEvent.tap);
  static Future<void> success() => play(SoundEvent.success);
  static Future<void> error() => play(SoundEvent.error);
}
