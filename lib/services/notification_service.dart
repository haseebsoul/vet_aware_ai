import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_preferences.dart';
import 'firebase_auth_service.dart';
import 'sound_service.dart';

/// In-app notification center + sound triggers.
///
/// There is no push-notification backend in this build, so notifications
/// are in-app: recorded locally (per uid) and, when signed in, mirrored
/// to Firestore `users/{uid}/notifications` so events addressed to
/// another user (new message, shared report, report status change)
/// reach their center. Sounds go through [SoundService] and respect:
/// the global notifications toggle, per-chat mute, quiet hours, and
/// dedupe by event/message ID (a message ID only ever sounds once,
/// across rebuilds, re-entry and app restarts).
enum NotificationKind {
  message,
  doctorReply,
  aiReply,
  reportShared,
  reportStatus,
  reportSent,
  reportReceived,
  appointment,
  order,
  payment,
  security,
  system,
}

/// User-facing mute categories (notification settings page).
enum NotificationCategory {
  messages('Messages', 'Chats and doctor replies'),
  ai('AI care', 'AI responses and guidance'),
  reports('Reports', 'Report sent, received and status updates'),
  appointments('Appointments', 'Bookings and reminders'),
  orders('Orders & payments', 'Store orders and payment updates'),
  security('Security', 'Sign-in and account alerts');

  const NotificationCategory(this.label, this.description);
  final String label;
  final String description;
}

extension NotificationKindLabel on NotificationKind {
  String get label => switch (this) {
    NotificationKind.message => 'Message',
    NotificationKind.doctorReply => 'Doctor reply',
    NotificationKind.aiReply => 'AI care',
    NotificationKind.reportShared => 'Report shared',
    NotificationKind.reportStatus => 'Report update',
    NotificationKind.reportSent => 'Report sent',
    NotificationKind.reportReceived => 'Report received',
    NotificationKind.appointment => 'Appointment',
    NotificationKind.order => 'Order',
    NotificationKind.payment => 'Payment',
    NotificationKind.security => 'Security',
    NotificationKind.system => 'VetAware',
  };
  SoundEvent get sound => switch (this) {
    NotificationKind.message => SoundEvent.message,
    NotificationKind.doctorReply => SoundEvent.doctorReply,
    NotificationKind.aiReply => SoundEvent.aiResponse,
    NotificationKind.reportShared => SoundEvent.reportReceived,
    NotificationKind.reportStatus => SoundEvent.pop,
    NotificationKind.reportSent => SoundEvent.reportSent,
    NotificationKind.reportReceived => SoundEvent.reportReceived,
    NotificationKind.appointment => SoundEvent.appointment,
    NotificationKind.order => SoundEvent.order,
    NotificationKind.payment => SoundEvent.payment,
    NotificationKind.security => SoundEvent.security,
    NotificationKind.system => SoundEvent.chime,
  };
  NotificationCategory? get category => switch (this) {
    NotificationKind.message ||
    NotificationKind.doctorReply => NotificationCategory.messages,
    NotificationKind.aiReply => NotificationCategory.ai,
    NotificationKind.reportShared ||
    NotificationKind.reportStatus ||
    NotificationKind.reportSent ||
    NotificationKind.reportReceived => NotificationCategory.reports,
    NotificationKind.appointment => NotificationCategory.appointments,
    NotificationKind.order ||
    NotificationKind.payment => NotificationCategory.orders,
    NotificationKind.security => NotificationCategory.security,
    NotificationKind.system => null,
  };
}

class AppNotification {
  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;
  final String? dedupeKey;

  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.dedupeKey,
  });

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    read: read ?? this.read,
    dedupeKey: dedupeKey,
  );

  Map<String, dynamic> toMap() => {
    'kind': kind.name,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'read': read,
    'dedupeKey': dedupeKey,
  };

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    DateTime? created;
    final raw = map['createdAt'];
    try {
      final dynamic v = raw;
      final result = v.toDate();
      if (result is DateTime) created = result;
    } catch (_) {}
    created ??= DateTime.tryParse(raw?.toString() ?? '');
    return AppNotification(
      id: id,
      kind: NotificationKind.values.firstWhere(
        (k) => k.name == map['kind'],
        orElse: () => NotificationKind.system,
      ),
      title: map['title']?.toString() ?? 'VetAware',
      body: map['body']?.toString() ?? '',
      createdAt: created ?? DateTime.now(),
      read: map['read'] as bool? ?? false,
      dedupeKey: map['dedupeKey']?.toString(),
    );
  }
}

/// Quiet-hours window (local time). Supports overnight ranges
/// (e.g. 22:00–07:00). Sounds are suppressed; notifications are still
/// recorded silently in the center.
class QuietHours {
  final bool enabled;
  final int startHour; // 0-23
  final int startMinute; // 0-59
  final int endHour; // 0-23
  final int endMinute; // 0-59
  const QuietHours({
    this.enabled = false,
    this.startHour = 22,
    this.startMinute = 0,
    this.endHour = 7,
    this.endMinute = 0,
  });

  int get _start => startHour * 60 + startMinute;
  int get _end => endHour * 60 + endMinute;

  bool contains(DateTime time) {
    if (!enabled || _start == _end) return false;
    final minute = time.hour * 60 + time.minute;
    if (_start < _end) return minute >= _start && minute < _end;
    return minute >= _start || minute < _end; // overnight
  }

  String get startLabel =>
      '${startHour.toString().padLeft(2, '0')}:'
      '${startMinute.toString().padLeft(2, '0')}';
  String get endLabel =>
      '${endHour.toString().padLeft(2, '0')}:'
      '${endMinute.toString().padLeft(2, '0')}';
  String get label => '$startLabel–$endLabel';
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _localPrefix = 'vetaware_notifications_center_';
  static const _seenPrefix = 'vetaware_notification_seen_';
  static const _quietPrefix = 'vetaware_quiet_hours_';
  static const _mutedCategoriesPrefix = 'vetaware_muted_categories_';
  static const int _maxStored = 100;
  static const int _maxSeenKeys = 300;

  final ValueNotifier<List<AppNotification>> localNotifications =
      ValueNotifier<List<AppNotification>>(const []);
  final ValueNotifier<QuietHours> quietHours = ValueNotifier<QuietHours>(
    const QuietHours(),
  );
  final ValueNotifier<Set<NotificationCategory>> mutedCategories =
      ValueNotifier<Set<NotificationCategory>>(const {});

  final Set<String> _seenKeys = {};
  bool _loaded = false;

  String get _uid => FirebaseAuthService.currentUser?.uid ?? 'guest';
  bool get _signedIn => FirebaseAuthService.currentUser != null;

  FirebaseFirestore? get _firestore {
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  int get localUnread => localNotifications.value.where((n) => !n.read).length;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = SharedPreferencesAsync();
      final raw = await prefs.getString('$_localPrefix$_uid');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          localNotifications.value = decoded
              .whereType<Map>()
              .map(
                (m) => AppNotification.fromMap(
                  m['id']?.toString() ?? '',
                  Map<String, dynamic>.from(m),
                ),
              )
              .where((n) => n.id.isNotEmpty)
              .toList();
        }
      }
      _seenKeys.addAll(
        await prefs.getStringList('$_seenPrefix$_uid') ?? const [],
      );
      final muted = await prefs.getStringList('$_mutedCategoriesPrefix$_uid');
      if (muted != null) {
        mutedCategories.value = NotificationCategory.values
            .where((c) => muted.contains(c.name))
            .toSet();
      }
      final quiet = await prefs.getString('$_quietPrefix$_uid');
      if (quiet != null && quiet.isNotEmpty) {
        final parts = quiet.split(':');
        if (parts.length == 3 || parts.length == 5) {
          quietHours.value = QuietHours(
            enabled: parts[0] == '1',
            startHour: int.tryParse(parts[1]) ?? 22,
            endHour: int.tryParse(parts[2]) ?? 7,
            startMinute: parts.length == 5 ? int.tryParse(parts[3]) ?? 0 : 0,
            endMinute: parts.length == 5 ? int.tryParse(parts[4]) ?? 0 : 0,
          );
        }
      }
    } catch (_) {
      // Notifications must never block the app.
    }
  }

  Future<void> setQuietHours(QuietHours value) async {
    quietHours.value = value;
    try {
      await SharedPreferencesAsync().setString(
        '$_quietPrefix$_uid',
        '${value.enabled ? 1 : 0}:${value.startHour}:${value.endHour}'
            ':${value.startMinute}:${value.endMinute}',
      );
    } catch (_) {}
  }

  Future<void> setCategoryMuted(
    NotificationCategory category,
    bool muted,
  ) async {
    final next = {...mutedCategories.value};
    muted ? next.add(category) : next.remove(category);
    mutedCategories.value = next;
    try {
      await SharedPreferencesAsync().setStringList(
        '$_mutedCategoriesPrefix$_uid',
        [for (final c in next) c.name],
      );
    } catch (_) {}
  }

  bool isCategoryMuted(NotificationKind kind) {
    final category = kind.category;
    return category != null && mutedCategories.value.contains(category);
  }

  bool get _soundAllowedNow =>
      AppPreferences.notificationsEnabled.value &&
      !quietHours.value.contains(DateTime.now());

  /// Records a notification for ME and plays its sound unless muted,
  /// in quiet hours, globally disabled, or already seen ([dedupeKey],
  /// e.g. a message ID — each key sounds/records at most once).
  /// Returns true when a new notification was recorded.
  Future<bool> notify({
    required NotificationKind kind,
    required String title,
    required String body,
    String? dedupeKey,
    bool chatMuted = false,
    bool playSound = true,
  }) async {
    await ensureLoaded();
    if (dedupeKey != null && _seenKeys.contains(dedupeKey)) return false;
    if (dedupeKey != null) {
      _seenKeys.add(dedupeKey);
      unawaited(_persistSeen());
    }
    final notification = AppNotification(
      id: 'n_${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      dedupeKey: dedupeKey,
    );
    localNotifications.value = [
      notification,
      ...localNotifications.value,
    ].take(_maxStored).toList();
    unawaited(_persistLocal());
    if (_signedIn) {
      // Mirror to my Firestore center so it survives device changes.
      unawaited(_writeRemote(_uid, notification));
    }
    if (playSound && !chatMuted && !isCategoryMuted(kind) && _soundAllowedNow) {
      await SoundService.play(kind.sound);
    }
    return true;
  }

  /// Writes a notification into ANOTHER user's center (message sent,
  /// report shared/status changed). Their device applies its own
  /// mute/quiet-hours/dedupe when it surfaces. Best-effort.
  Future<void> notifyUser({
    required String recipientUid,
    required NotificationKind kind,
    required String title,
    required String body,
    String? dedupeKey,
  }) async {
    if (recipientUid.isEmpty || recipientUid == _uid) return;
    final notification = AppNotification(
      id: dedupeKey ?? 'n_${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      dedupeKey: dedupeKey,
    );
    await _writeRemote(recipientUid, notification);
  }

  Future<void> _writeRemote(String uid, AppNotification notification) async {
    final firestore = _firestore;
    if (firestore == null) return;
    try {
      await firestore
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(notification.id)
          .set({
            ...notification.toMap(),
            'senderUid': FirebaseAuthService.currentUser?.uid,
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Center contents: Firestore stream when signed in (includes events
  /// other users addressed to me), otherwise the local list.
  Stream<List<AppNotification>> watchNotifications() {
    final firestore = _firestore;
    final uid = FirebaseAuthService.currentUser?.uid;
    if (firestore == null || uid == null) {
      return Stream.value(localNotifications.value);
    }
    return firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(_maxStored)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((d) => AppNotification.fromMap(d.id, d.data()))
              .toList(),
        )
        // On a Firestore error fall back to the local list. (A plain
        // handleError callback return value is NOT emitted by a Stream,
        // which left the center showing a false empty state.)
        .transform(
          StreamTransformer<
            List<AppNotification>,
            List<AppNotification>
          >.fromHandlers(
            handleError: (error, stackTrace, sink) =>
                sink.add(localNotifications.value),
          ),
        );
  }

  /// Marks a single notification read (local copy + Firestore mirror).
  Future<void> markRead(AppNotification notification) async {
    if (notification.read) return;
    localNotifications.value = localNotifications.value
        .map((n) => n.id == notification.id ? n.copyWith(read: true) : n)
        .toList();
    unawaited(_persistLocal());
    final firestore = _firestore;
    final uid = FirebaseAuthService.currentUser?.uid;
    if (firestore == null || uid == null) return;
    try {
      // set+merge, not update: a local-only notification has no
      // Firestore doc yet and update() would fail silently.
      await firestore
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(notification.id)
          .set({
            ...notification.toMap(),
            'createdAt': Timestamp.fromDate(notification.createdAt),
            'read': true,
          }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> markAllRead(List<AppNotification> notifications) async {
    localNotifications.value = localNotifications.value
        .map((n) => n.copyWith(read: true))
        .toList();
    unawaited(_persistLocal());
    final firestore = _firestore;
    final uid = FirebaseAuthService.currentUser?.uid;
    if (firestore == null || uid == null) return;
    try {
      final batch = firestore.batch();
      for (final notification in notifications.where((n) => !n.read)) {
        // set+merge per doc: one missing doc must not fail the batch.
        batch.set(
          firestore
              .collection('users')
              .doc(uid)
              .collection('notifications')
              .doc(notification.id),
          {
            ...notification.toMap(),
            'createdAt': Timestamp.fromDate(notification.createdAt),
            'read': true,
          },
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    } catch (_) {}
  }

  /// Marks dedupe keys as seen without notifying — used to seed existing
  /// chat history so old messages never sound on first open.
  Future<void> seedSeen(Iterable<String> keys) async {
    await ensureLoaded();
    _seenKeys.addAll(keys);
    await _persistSeen();
  }

  bool hasSeen(String key) => _seenKeys.contains(key);

  Future<void> _persistLocal() async {
    try {
      await SharedPreferencesAsync().setString(
        '$_localPrefix$_uid',
        jsonEncode([
          for (final n in localNotifications.value) {'id': n.id, ...n.toMap()},
        ]),
      );
    } catch (_) {}
  }

  Future<void> _persistSeen() async {
    try {
      final keys = _seenKeys.toList();
      await SharedPreferencesAsync().setStringList(
        '$_seenPrefix$_uid',
        keys.length > _maxSeenKeys
            ? keys.sublist(keys.length - _maxSeenKeys)
            : keys,
      );
    } catch (_) {}
  }
}
