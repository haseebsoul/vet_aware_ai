import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'firebase_auth_service.dart';
import 'notification_service.dart';

/// Background/terminated FCM handler. Must be a top-level function.
/// Records into the notification center; dedupe by FCM message ID in
/// [NotificationService] means a message delivered to both the
/// background and foreground handlers only ever sounds once.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Already initialized in this isolate.
  }
  await PushNotificationService.handleRemoteMessage(message);
}

/// FCM push wiring (foreground + background + opened-app), feeding the
/// in-app notification center so push and in-app events share one
/// inbox, one sound policy (categories/quiet hours/mute) and one
/// dedupe set keyed by message ID.
///
/// Web is guarded: FCM web needs a VAPID key + service worker that are
/// not configured, so push is skipped there and the in-app center
/// still works. iOS/APNs requires a physical device + APNs key —
/// see docs/NOTIFICATIONS.md (UNVERIFIED on device).
class PushNotificationService {
  PushNotificationService._();
  static bool _started = false;

  /// Optional hook for payload routing (data['route']) when a push is
  /// tapped. Set by the app shell; null = just record in the center.
  static void Function(String route)? onRouteRequested;

  static Future<void> initialize() async {
    if (_started || kIsWeb) return;
    _started = true;
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      // Foreground: FCM does not show a banner, so we surface it in
      // the center with its category sound ourselves.
      FirebaseMessaging.onMessage.listen(handleRemoteMessage);
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        unawaited(handleRemoteMessage(message));
        final route = message.data['route']?.toString();
        if (route != null && route.isNotEmpty) onRouteRequested?.call(route);
      });
      final initial = await messaging.getInitialMessage();
      if (initial != null) await handleRemoteMessage(initial);
      await _saveToken(await messaging.getToken());
      messaging.onTokenRefresh.listen(_saveToken);
    } catch (_) {
      // Push must never block startup (no Firebase in tests, no
      // permission, simulator without APNs, …).
    }
  }

  /// Shared foreground/background path. Dedupe key is the FCM
  /// message ID (falling back to a data-provided event ID).
  static Future<void> handleRemoteMessage(RemoteMessage message) async {
    final kind = NotificationKind.values.firstWhere(
      (k) => k.name == message.data['kind'],
      orElse: () => NotificationKind.system,
    );
    await NotificationService.instance.notify(
      kind: kind,
      title: message.notification?.title ?? message.data['title'] ?? 'VetAware',
      body: message.notification?.body ?? message.data['body'] ?? '',
      dedupeKey: message.messageId ?? message.data['eventId']?.toString(),
    );
  }

  static Future<void> _saveToken(String? token) async {
    final uid = FirebaseAuthService.uid;
    if (token == null || token.isEmpty || uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}
