# Phase 3 (premium UI) + Phase 4 (free backend) audit — 2026-12-23

Branch `repair/complete-fix`, zero paid actions, no `main`, no force-push.

## Phase 3 findings

- Design system: Burgundy/Ivory tokens, Manrope, `VetMotion`
  (fast 140ms / medium 320ms / reveal 520ms / page 340ms, reduced-motion
  aware) in `lib/design_system/`. Screens audited against it: landing,
  login, signup, home, my pets, discover, health, messages, profile,
  doctors, store, cart, notifications, settings.
- Dead controls: grep for `onPressed: () {}` / `onTap: () {}` /
  `onPressed: null` in `lib/` — none found. `VetSectionHeading` no longer
  renders an action label without a handler (Step 1 commit).
- Animation consistency defect: bottom nav and login/signup segmented
  controls hardcoded 220/200ms `AnimatedContainer` durations, ignoring
  `VetMotion` tokens and reduced-motion. Fixed to
  `VetMotion.duration(context, VetMotion.fast)`.
- Responsive/overflow: added `test/responsive_overflow_test.dart`
  pumping the main screens at 320x568 with 1.3x text scale and failing
  on any layout exception (overflow). Screenshots regenerated into
  `docs/ui-review/after/` via the existing golden test.
- Truncation: bottom-nav labels already `maxLines: 1` + ellipsis with
  Semantics labels; AppBar titles short. Remaining truncation risk is
  covered by the narrow-width test above.

## Phase 4 findings (free Spark backend only)

- Notification persistence defect: `markRead`/`markAllRead` used
  Firestore `update()`, which fails (silently caught) when the
  notification doc does not exist yet (local-only events), so read state
  never reached Firestore and one missing doc failed the whole batch.
  Fixed to `set(..., merge: true)` with the full notification map.
- Notification stream defect: `watchNotifications()` used
  `handleError((_) => localNotifications.value)` — a Stream error
  handler's return value is not emitted, so a Firestore error left the
  center/badge with no data (false "No notifications yet"). Fixed to
  emit the local list on error.
- Notifications screen now distinguishes loading from empty instead of
  showing the empty state while the first snapshot is pending.
- Honest unavailable labelling verified in UI text (not just comments):
  live AI = "Guided triage fallback — live AI unavailable"
  (`ai_chat_screen.dart`), online payment = "Cash on delivery. Online
  payment is not available yet" (`cart_screen.dart`), push = "Push
  notifications are not set up yet" (`notifications_screen.dart`),
  calling screen is an explicit unavailable state, pet photos are
  compressed base64 in Firestore (no Firebase Storage claim anywhere).
- Not done (zero-paid rule): Cloud Functions deploy, live AI key,
  Firebase Storage, online payments — see
  `docs/HUMAN_ASSISTANCE_REQUIRED.md`.

## Evidence (2026-12-23)

- `flutter analyze`: No issues found.
- Responsive test: initially failed login (63px right), home (14px
  bottom), store (39px right) at 320px/1.3x text; fixed remember-me
  row (Expanded+ellipsis), home pet-rail height now scales with text
  size, store sort dropdown Flexible+isExpanded. Now 12/12 pass.
- Non-golden tests run per-file (parallel run filled /tmp and hung;
  /tmp cleaned of own stale dirs 68% -> 1%): 152/152 pass including
  new markRead/markAllRead/watch test.
- Golden screenshots regenerated: 18/18, only
  `docs/ui-review/after/store.png` changed (sort dropdown layout);
  visually inspected — catalog note honestly states availability/
  delivery confirmed on order, cash on delivery.
