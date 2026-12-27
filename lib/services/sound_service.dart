import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_preferences.dart';
import 'firebase_auth_service.dart';

/// Real custom-sound playback for VetAware.
///
/// Every [SoundEvent] maps to its own original generated WAV in
/// `assets/sounds/` (synthesized tones, no sampled sounds) and is played
/// through `audioplayers` (web + Android + iOS) at the user's configured
/// volume — no generic [SystemSound] clicks.
///
/// Playback is gated, in order, by:
///  1. the sound profile ([SoundProfile]: silent = nothing, minimal =
///     outcome/alert events only; soft/playful also scale the volume),
///  2. per-category mute and quiet hours for notification-category
///     events (read from the same persisted keys the notification
///     settings write, so those toggles control this player too —
///     importing NotificationService here would be circular),
///  3. throttling (same event at most once per [SoundService.throttle])
///     and optional caller dedupe keys,
///  4. the global mute switch and volume slider in [AppPreferences].
///
/// Haptics follow the profile: global mute/volume-0 keep haptics (per
/// the settings copy), but category-mute/quiet-hours/throttled events
/// stay completely silent, vibration included.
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

  /// Multiplier applied on top of the user's volume slider.
  double get volumeFactor => switch (this) {
    SoundProfile.soft => 0.75,
    SoundProfile.playful => 1.0,
    SoundProfile.minimal => 0.85,
    SoundProfile.silent => 0.0,
  };

  /// Whether this profile wants [event] to make a sound at all.
  bool allows(SoundEvent event) => switch (this) {
    SoundProfile.soft || SoundProfile.playful => true,
    SoundProfile.minimal => switch (event) {
      SoundEvent.success ||
      SoundEvent.error ||
      SoundEvent.security ||
      SoundEvent.doctorReply ||
      SoundEvent.reportReceived ||
      SoundEvent.appointmentConfirmed => true,
      _ => false,
    },
    SoundProfile.silent => false,
  };
}

/// Mute categories. The first six names intentionally match the
/// persisted `NotificationCategory` names written by the notification
/// settings screen; [ui] covers in-app feedback that no notification
/// toggle (or quiet-hours window) should suppress.
enum SoundCategory { messages, ai, reports, appointments, orders, security, ui }

enum SoundEvent {
  tap('assets/sounds/tap.wav', 'Tap', SoundCategory.ui),
  pop('assets/sounds/pop.wav', 'Pop', SoundCategory.ui),
  success('assets/sounds/success.wav', 'Success', SoundCategory.ui),
  error('assets/sounds/error.wav', 'Error', SoundCategory.ui),
  chime('assets/sounds/chime.wav', 'Chime', SoundCategory.ui),
  // Distinct original generated tone per notification event.
  message(
    'assets/sounds/message.wav',
    'Incoming message',
    SoundCategory.messages,
  ),
  doctorReply(
    'assets/sounds/doctor_reply.wav',
    'Doctor reply',
    SoundCategory.messages,
  ),
  aiResponse('assets/sounds/ai_response.wav', 'AI response', SoundCategory.ai),
  reportSent(
    'assets/sounds/report_sent.wav',
    'Report sent',
    SoundCategory.reports,
  ),
  reportReceived(
    'assets/sounds/report_received.wav',
    'Report received',
    SoundCategory.reports,
  ),
  appointment(
    'assets/sounds/appointment.wav',
    'Appointment',
    SoundCategory.appointments,
  ),
  appointmentRequest(
    'assets/sounds/appointment_request.wav',
    'Appointment request',
    SoundCategory.appointments,
  ),
  appointmentConfirmed(
    'assets/sounds/appointment_confirmed.wav',
    'Appointment confirmed',
    SoundCategory.appointments,
  ),
  productAdded(
    'assets/sounds/product_added.wav',
    'Product added',
    SoundCategory.orders,
  ),
  order('assets/sounds/order.wav', 'Order placed', SoundCategory.orders),
  payment('assets/sounds/payment.wav', 'Payment', SoundCategory.orders),
  security(
    'assets/sounds/security.wav',
    'Security alert',
    SoundCategory.security,
  );

  const SoundEvent(this.asset, this.label, this.category);

  /// Bundled WAV asset; unique per event.
  final String asset;
  final String label;
  final SoundCategory category;

  /// Path handed to audioplayers' [AssetSource] (relative to `assets/`).
  String get assetSourcePath => asset.replaceFirst('assets/', '');
}

/// Quiet-hours window (local time, overnight ranges supported), parsed
/// from the same persisted `enabled:startHour:endHour[:startMinute:endMinute]` value the
/// notification settings store.
class SoundQuietHours {
  final bool enabled;
  final int startHour; // 0-23
  final int startMinute; // 0-59
  final int endHour; // 0-23
  final int endMinute; // 0-59
  const SoundQuietHours({
    this.enabled = false,
    this.startHour = 22,
    this.startMinute = 0,
    this.endHour = 7,
    this.endMinute = 0,
  });

  bool contains(DateTime time) {
    final start = startHour * 60 + startMinute;
    final end = endHour * 60 + endMinute;
    if (!enabled || start == end) return false;
    final minute = time.hour * 60 + time.minute;
    if (start < end) return minute >= start && minute < end;
    return minute >= start || minute < end; // overnight
  }

  static SoundQuietHours parse(String? raw) {
    final parts = raw?.split(':') ?? const [];
    if (parts.length != 3 && parts.length != 5) {
      return const SoundQuietHours();
    }
    return SoundQuietHours(
      enabled: parts[0] == '1',
      startHour: int.tryParse(parts[1]) ?? 22,
      endHour: int.tryParse(parts[2]) ?? 7,
      startMinute: parts.length == 5 ? int.tryParse(parts[3]) ?? 0 : 0,
      endMinute: parts.length == 5 ? int.tryParse(parts[4]) ?? 0 : 0,
    );
  }
}

class SoundService {
  SoundService._();

  /// Same event never sounds more often than this (burst protection for
  /// e.g. a chat sync delivering several messages at once).
  static const Duration throttle = Duration(milliseconds: 350);

  /// How long a caller-supplied dedupe key suppresses repeats.
  static const Duration dedupeWindow = Duration(minutes: 10);

  // Persisted keys shared with NotificationService / its settings UI.
  static const _quietPrefix = 'vetaware_quiet_hours_';
  static const _mutedCategoriesPrefix = 'vetaware_muted_categories_';

  /// Test seam: receives every requested event, before gating (legacy
  /// semantics existing tests rely on).
  static void Function(SoundEvent event)? debugListener;

  /// Test seam: when set, receives (event, effective volume) instead of
  /// the real audioplayers pool, but only when playback passes every
  /// gate — i.e. exactly when a sound would be heard.
  static Future<void> Function(SoundEvent event, double volume)?
  debugPlayerOverride;

  /// Test seams for the category/quiet-hours gates and the clock. When
  /// either gate override is set, persisted values are not read.
  static Set<SoundCategory>? debugMutedCategories;
  static SoundQuietHours? debugQuietHours;
  static DateTime Function()? debugNow;

  static DateTime get _now => debugNow?.call() ?? DateTime.now();

  static final Map<SoundEvent, DateTime> _lastPlayed = {};
  static final Map<String, DateTime> _dedupeKeys = {};

  /// Clears throttle/dedupe state (tests; account switch).
  static void debugReset() {
    _lastPlayed.clear();
    _dedupeKeys.clear();
  }

  static bool get _audible =>
      !AppPreferences.soundMuted.value &&
      AppPreferences.soundVolume.value > 0.01;

  /// Volume actually sent to the player for the current settings.
  static double get effectiveVolume =>
      (AppPreferences.soundVolume.value *
              AppPreferences.soundProfile.value.volumeFactor)
          .clamp(0.0, 1.0);

  /// Plays [event] if every gate allows it. Returns true only when a
  /// sound was actually dispatched to the player. [dedupeKey] (e.g. a
  /// message ID) suppresses repeats of the same logical event for
  /// [dedupeWindow], on top of the per-event [throttle].
  static Future<bool> play(SoundEvent event, {String? dedupeKey}) async {
    debugListener?.call(event);
    final profile = AppPreferences.soundProfile.value;
    if (!profile.allows(event)) {
      // Silent profile: no sound, but haptics if the user kept them on.
      if (profile == SoundProfile.silent) await _haptic(event);
      return false;
    }
    if (event.category != SoundCategory.ui &&
        await _categoryOrQuietSuppressed(event)) {
      return false; // muted category / quiet hours: fully silent
    }
    final now = _now;
    final last = _lastPlayed[event];
    if (last != null && now.difference(last) < throttle) return false;
    if (dedupeKey != null) {
      final seen = _dedupeKeys[dedupeKey];
      if (seen != null && now.difference(seen) < dedupeWindow) return false;
      _dedupeKeys[dedupeKey] = now;
      if (_dedupeKeys.length > 500) {
        _dedupeKeys.removeWhere((_, at) => now.difference(at) >= dedupeWindow);
      }
    }
    _lastPlayed[event] = now;
    await _haptic(event);
    if (!_audible) return false; // global mute / volume 0: haptics only
    await _dispatch(event, effectiveVolume);
    return true;
  }

  /// Explicit preview from sound settings: plays the real WAV at the
  /// current volume even if the profile/category/quiet-hours would
  /// suppress it in normal use, so users can hear what they are
  /// choosing. Global mute and volume still apply. Returns true when a
  /// sound was dispatched.
  static Future<bool> preview(SoundEvent event) async {
    debugListener?.call(event);
    if (!_audible) return false;
    final profile = AppPreferences.soundProfile.value;
    // Silent profile has a 0 factor; preview at the raw slider volume.
    final volume = profile == SoundProfile.silent
        ? AppPreferences.soundVolume.value.clamp(0.0, 1.0)
        : effectiveVolume;
    _lastPlayed[event] = _now;
    await _dispatch(event, volume);
    return true;
  }

  static Future<bool> tap() => play(SoundEvent.tap);
  static Future<bool> success() => play(SoundEvent.success);
  static Future<bool> error() => play(SoundEvent.error);

  /// True when [event]'s category is muted or quiet hours are active,
  /// per the values persisted by the notification settings.
  static Future<bool> _categoryOrQuietSuppressed(SoundEvent event) async {
    var muted = debugMutedCategories;
    var quiet = debugQuietHours;
    if (muted == null || quiet == null) {
      try {
        final uid = FirebaseAuthService.currentUser?.uid ?? 'guest';
        final prefs = SharedPreferencesAsync();
        if (muted == null) {
          final names =
              await prefs.getStringList('$_mutedCategoriesPrefix$uid') ??
              const <String>[];
          muted = SoundCategory.values
              .where((c) => names.contains(c.name))
              .toSet();
        }
        quiet ??= SoundQuietHours.parse(
          await prefs.getString('$_quietPrefix$uid'),
        );
      } catch (_) {
        // Preferences unavailable (tests/startup): don't block sounds.
        muted ??= const {};
        quiet ??= const SoundQuietHours();
      }
    }
    return muted.contains(event.category) || quiet.contains(_now);
  }

  // Small round-robin pool so a new sound never cuts off the previous
  // one mid-tone. Players are created lazily on first use.
  static final List<AudioPlayer> _pool = [];
  static int _poolIndex = 0;
  static const int _poolSize = 4;

  static Future<void> _dispatch(SoundEvent event, double volume) async {
    final override = debugPlayerOverride;
    if (override != null) {
      await override(event, volume);
      return;
    }
    try {
      final player = _nextPlayer();
      await player.play(
        AssetSource(event.assetSourcePath),
        volume: volume,
        ctx: _audioContext,
      );
    } catch (_) {
      // Audio must never break the app: web autoplay policy before the
      // first user gesture, missing platform plugin in tests, etc.
    }
  }

  static AudioPlayer _nextPlayer() {
    if (_pool.length < _poolSize) {
      final player = AudioPlayer();
      // onError: plugin-init failures (e.g. widget tests with no
      // platform implementation) must not escape as unhandled errors.
      unawaited(player.setReleaseMode(ReleaseMode.stop).onError((_, _) {}));
      _pool.add(player);
      return player;
    }
    _poolIndex = (_poolIndex + 1) % _poolSize;
    return _pool[_poolIndex];
  }

  /// UI/notification tones: respect the iOS silent switch (ambient) and
  /// don't steal audio focus from other apps on Android. Ignored on web.
  static final AudioContext _audioContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  static Future<void> _haptic(SoundEvent event) async {
    if (!AppPreferences.hapticsEnabled.value) return;
    try {
      switch (event) {
        case SoundEvent.tap:
          await HapticFeedback.selectionClick();
        case SoundEvent.pop || SoundEvent.productAdded:
          await HapticFeedback.lightImpact();
        case SoundEvent.error || SoundEvent.security:
          await HapticFeedback.heavyImpact();
        case SoundEvent.success ||
            SoundEvent.chime ||
            SoundEvent.message ||
            SoundEvent.doctorReply ||
            SoundEvent.aiResponse ||
            SoundEvent.reportSent ||
            SoundEvent.reportReceived ||
            SoundEvent.appointment ||
            SoundEvent.appointmentRequest ||
            SoundEvent.appointmentConfirmed ||
            SoundEvent.order ||
            SoundEvent.payment:
          await HapticFeedback.mediumImpact();
      }
    } catch (_) {
      // Haptics unavailable (web/desktop/tests): ignore.
    }
  }
}
