# VetAware notifications & sounds

## What exists

- **Notification center** (`lib/screens/notification_center_screen.dart`,
  route `/notifications`): inbox for both roles (owner/doctor), unread
  badges, mark-all-read. Bell with badge sits in the Home masthead.
- **Settings** (`/notification-settings`): master toggle, per-category
  mute (Messages, AI care, Reports, Appointments, Orders & payments,
  Security), quiet hours (overnight supported), sound profile
  (Soft/Playful/Minimal/Silent), volume, mute-all. Muted categories and
  quiet hours still record silently in the inbox.
- **Sounds**: distinct original generated tones per event in
  `assets/sounds/` (synthesised by `tool/generate_sounds.py`, no sampled
  or Apple sounds): `message`, `doctor_reply`, `ai_response`,
  `report_sent`, `report_received`, `appointment`, `order`, `payment`,
  `security`, plus UI `tap`/`pop`/`success`/`error`/`chime`.
  Playback today uses Flutter's built-in `SystemSound` + `HapticFeedback`
  via `SoundService` (no audio plugin); each `SoundEvent` names its WAV
  asset so a real player can be dropped in without changing callers.
  Note: `SystemSound` has no per-app volume, so volume currently acts
  as a threshold (0 = silent) until a player is added.
- **In-app events**: `NotificationService` records locally per uid and
  mirrors to Firestore `users/{uid}/notifications`; other users can be
  notified via `notifyUser`. Dedupe by event/message ID: each key
  records/sounds at most once, across restarts.
- **Report sharing statuses** (`lib/services/report_workflow.dart`):
  Draft → Sent → Viewed → Accepted → In Review → Completed → Closed,
  with role-gated transitions and a status history.

## Push (FCM)

`firebase_messaging` (justified: it is the only FCM/APNs route; no
built-in Flutter equivalent) is wired in
`lib/services/push_notification_service.dart`:

- Foreground (`onMessage`), background/terminated
  (`onBackgroundMessage` top-level handler), opened-app
  (`onMessageOpenedApp`, `getInitialMessage`) all funnel into the
  notification center with **dedupe by FCM message ID**.
- Payload: `notification.title/body`, `data.kind` (a `NotificationKind`
  name, e.g. `doctorReply`), optional `data.route`, `data.eventId`.
- Registration uses the FID-based API (`register()` / `onRegistered`,
  replacing the deprecated `getToken` / `onTokenRefresh`): the Firebase
  Installation ID is saved to `users/{uid}.fcmInstallationIds`
  (arrayUnion) as the direct-send target. This needs the platform
  flags `firebase_messaging_installation_id_enabled` (AndroidManifest)
  and `FirebaseMessagingInstallationIdEnabled` (iOS/macOS Info.plist),
  which are set. A server/Cloud Function still needs to send the
  actual FCM messages to those installation IDs — no sender is
  included, and end-to-end push remains UNVERIFIED on device.
- **Web is guarded/skipped**: FCM web needs a VAPID key and a
  `firebase-messaging-sw.js` service worker, which are not configured.
  The in-app center works on web regardless.

## iOS / APNs — UNVERIFIED

APNs push on iOS is **UNVERIFIED**: it has not been tested on a
physical iPhone. Before claiming it works, someone must:

1. Enable Push Notifications + Background Modes (remote notifications)
   capabilities for the Runner target in Xcode.
2. Upload an APNs auth key (`.p8`) to Firebase Console →
   Project settings → Cloud Messaging.
3. Test on a **physical device** (the iOS simulator cannot receive
   APNs push): foreground, background and terminated delivery, badge,
   and sound.
4. Confirm `GoogleService-Info.plist` matches the Firebase project.

Android FCM likewise needs a device/emulator with Google Play services
and a real send from Firebase Console/Cloud Functions to verify
end-to-end; only the client handling code is in place.
