# VetAware AI — Discrepancy Matrix

Audited 2026-12-21 on branch `repair/complete-fix`, HEAD
`f4599d2735775dfd2bbe65569970e82987698519`
("Corrective pass: CI on repair branch, asset/sound manifests, doctor
dashboard audit"). Working tree was clean before this file was created.

Method: static audit of the actual repo only — `git ls-files`, file
contents, and greps over `lib/`, `test/`, `functions/`, `firestore.rules`,
`firebase.json`, `pubspec.yaml`, `.github/workflows/flutter-ci.yml`, plus
the prior audits `docs/SRS_V3_AUDIT.md`,
`docs/MASTER_REQUIREMENTS_TRACEABILITY.md`,
`docs/DOCTOR_DIRECTORY_SOURCES.md`, `docs/DOCTOR_DASHBOARD_AUDIT.md`,
`docs/SOUND_INVENTORY.md`, `docs/ASSET_MANIFEST.md`, and
`docs/NOTIFICATIONS.md`. No live Firebase account, device, provider, or
deployed site was exercised in this audit, and no test suite was run for
it; anything needing those is marked UNVERIFIED or BLOCKED, never PASS.
Sample/demo data is labelled as such and is never counted as live data.

Status key: PASS = implemented and evidenced in repo/tests; PARTIAL =
present but incomplete against SRS v3; FAIL = required behaviour absent
or contradicted by the code; BLOCKED = cannot complete without an
external account, key, merchant, SDK, or owner decision; UNVERIFIED =
code exists but the claim cannot be evidenced from this repo.

## Evidence snapshot (all counts derived by command at HEAD above)

### Tracked files — `git ls-files` = 444

By extension: png 122, dart 87, jpg 68, md 46, wav 17, xcconfig 8, h 8,
xml 7, swift 7, plist 7, gitignore 7, txt 6, json 6, ttf 5, cpp 4, cc 4,
xcworkspacedata 3, kts 3, yaml 2, xcsettings 2, xcscheme 2, storyboard 2,
py 2, properties 2, pbxproj 2, entitlements 2, cmake 2, and 1 each of
yml, xib, rc, metadata, manifest, lock, kt, js, ico, html, rules.
No extensionless tracked files.

By top-level directory: assets 92, docs 71, lib 68, test 50, ios 40,
macos 28, specs 25, android 19, windows 18, linux 10, web 7, tool 3,
functions 2, .specify 2, and 1 each of pubspec.yaml, pubspec.lock,
firestore.rules, firebase.json, analysis_options.yaml, README.md,
.metadata, .gitignore, .github.

Tracked binaries (png+jpg+wav+ttf+ico) = 122+68+17+5+1 = 213, matching
the total in `docs/ASSET_MANIFEST.md` (which was generated at the earlier
HEAD `0528a48`, so its per-file hashes should be regenerated, not assumed
current).

### Screens and routes

- `lib/screens/` = 33 Dart files containing 46 classes whose names end in
  `Screen` or `Shell` (counted by `^class …(Screen|Shell)$`), including
  screens that live inside multi-screen files (`slice5_screens.dart`
  1,718 lines, `slice5_clinical.dart` 808 lines, `booking_screen.dart`,
  `cart_screen.dart`, `discover_screen.dart`, `doctors_screen.dart`,
  `pet_care_awareness_screen.dart`).
- `lib/main.dart` `_onGenerateRoute` has 34 named `case '/…'` routes:
  `/`, `/landing`, `/welcome`, `/theme-settings`, `/sound-settings`,
  `/notifications`, `/notification-settings`, `/login`, `/signup`,
  `/profile`, `/home`, `/pets`, `/discover`, `/health`, `/messages`,
  `/check` and `/learn` (legacy aliases), `/search`, `/store`, `/cart`,
  `/doctors`, `/doctor-dashboard`, `/admin`, `/care-tools`,
  `/medications`, `/family-sharing`, `/emergency-qr`, `/lost-found`,
  `/reviews`, `/doctor-tools`, `/clinic-workspace`, `/shelter-workspace`,
  `/vendor-workspace`, `/pet-profile`. Unknown routes and a
  `/pet-profile` without pet arguments render an error screen instead of
  crashing.
- The remaining screens (add-pet, AI chat/report, booking, call, chat
  detail, check, shared reports, adoption/product/doctor/article detail,
  checkout, order history, my appointments) are reached by imperative
  `Navigator` pushes, not named routes — so route count understates
  screen count, and deep-linking those screens is not possible.
- Owner shell (`main_shell.dart`): 5 tabs — Home, My Pets, Discover,
  Health, Messages. A signed-in doctor is diverted to
  `DoctorDashboardScreen` instead. Doctor dashboard: 6 tabs — Dashboard,
  Cases, Schedule, Clinical, Messages, Profile (Clinical has SOAP /
  Prescriptions / Lab sub-tabs). Per `docs/DOCTOR_DASHBOARD_AUDIT.md`:
  2 PASS, 9 PARTIAL, 3 FAIL sections.
- Auth gating is inconsistent by design and worth noting: `/welcome`,
  `/theme-settings`, `/sound-settings`, `/notifications`, and
  `/notification-settings` are reachable signed-out, while most content
  routes redirect signed-out users to `/login` — including the doctor
  directory, so visitor browsing promised by the landing page stops at
  the directory door.

### pubspec assets vs tracked files

- `pubspec.yaml` bundles three asset directories (`assets/images/`,
  `assets/images/pets/`, `assets/sounds/`) and declares the Manrope font
  family from 5 files under `assets/fonts/` (weights 400–800). Fonts are
  declared under `fonts:`, not `assets:`, which is correct Flutter usage
  but means an assets-only check misses them.
- On disk and tracked agree exactly: `assets/` has 92 files on disk and
  92 tracked (jpg 68, wav 17, ttf 5, png 1, md 1), with no untracked or
  ignored asset files. Breakdown: `assets/images/pets/` 50,
  `assets/images/` top level 20 (18 jpg, `app_icon.png`, `CREDITS.md`),
  `assets/sounds/` 17, `assets/fonts/` 5.
- Because whole directories are bundled, `assets/images/CREDITS.md` and
  `assets/images/app_icon.png` ship inside the app bundle whether or not
  the UI references them.
- The 50 pet images have 50 distinct SHA-256 hashes (recomputed in this
  audit). Across all 70 files under `assets/images/` there are only 68
  distinct hashes: `kitten.jpg` = `pet_login.jpg` and `pet_signup.jpg` =
  `rabbit.jpg` are exact duplicates under two names (also recorded in
  `docs/ASSET_MANIFEST.md`).
- Sample-doctor photos are `doc1.jpg`, `doc2.jpg`, `doc3.jpg`, `doc4.jpg`,
  `doc6.jpg` — there is no `doc5.jpg`; the gap is cosmetic but shows the
  set was pruned without renumbering.
- `test/pet_photo_test.dart` references `assets/images/pet_care_hero.png`,
  which does not exist in the repo (`docs/ASSET_PROVENANCE.md` confirms
  this); it is a test fixture path, not a bundled asset, but it reads as
  a missing asset to anyone grepping references.

### Firebase config, rules, functions

- `firebase.json` declares only three things: Firestore rules
  (`firestore.rules`), FlutterFire platform config for project
  `vetaware-ai-a4` (android + web app IDs), and Hosting (`build/web`
  with an SPA rewrite). There is no `functions`, `storage`, `emulators`,
  or `firestore.indexes` section — so `firebase deploy` from this repo
  would not deploy the Cloud Function, any Storage rules, or indexes.
- `lib/firebase_options.dart` exists locally but is gitignored and
  untracked; `android/app/google-services.json` is gitignored and absent;
  `ios/Runner/GoogleService-Info.plist` is absent and untracked. A fresh
  clone therefore cannot build a Firebase-connected Android/iOS app
  without regenerating config. CI works around this by copying the
  placeholder `tool/ci/firebase_options.dart` (compile-only, zeroed IDs).
- `firestore.rules` is 316 lines with 21 `match` blocks covering
  `users/{uid}` and subcollections (pets, orders, adoptionInquiries,
  aiConversations, supportTickets, notifications, slice5Records),
  `appointments`, legacy top-level `messages`,
  `conversations/{id}/messages`, `doctors`, `adoptionListings`,
  `products`, `sharedReports`, `petShares`, `lostFoundPosts`, and
  `appointmentReviews`. Client code references 16 distinct collection
  names; `adoptionListings` and `products` have rules but no client
  reads (the UI uses the bundled demo catalogue instead).
- No Firebase Storage anywhere: no `firebase_storage` dependency, no
  `storage.rules`, no Storage section in `firebase.json`. The
  `storageBucket` value exists only inside the generated options file.
  Images and voice notes therefore travel as size-capped base64 in
  Firestore documents.
- `functions/` is 2 tracked files (`index.js`, `package.json`, Node 20,
  firebase-functions v5 / firebase-admin v12). It defines one HTTPS
  function, `aiChat`, which verifies the caller's Firebase ID token,
  requires a consent flag, reads Gemini/OpenRouter keys from Secret
  Manager — and then returns HTTP 501 ("proxy deployed skeleton;
  provider call wiring pending secret setup"). The provider call itself
  is not implemented, and because `firebase.json` has no `functions`
  section, even the skeleton is not deployable from this repo as-is.
- Role is a Firestore field on `users/{uid}` guarded by rules (no custom
  claims, no `setCustomUserClaims` anywhere, no App Check, no rate
  limiting, no audit-log collection; greps for those terms return 0).

### Doctor directory

- Two different doctor datasets coexist. `lib/data/doctor_directory.dart`
  holds 24 source-backed public-directory entries (Lahore 18, Karachi 5,
  Islamabad 1) transcribed from 7 source URLs across 6 organisations,
  checked 2026-12-21, every entry labelled "Public directory —
  unclaimed, not a VetAware member", with initials avatars and no
  invented ratings, fees, or photos (`docs/DOCTOR_DIRECTORY_SOURCES.md`).
  This meets the SRS 20+ source-backed target on count.
- `lib/data/doctors.dart` still holds 5 invented sample doctors with
  ratings, fees, availability text, and stock photos. They remain the
  primary dataset: the Doctors screen's bookable list, the Home doctor
  rail, global search, the AI report share picker, the admin screen, and
  the doctor-dashboard sample mode all read `sampleDoctors`; the 24 real
  entries appear only in a separate "Public vet directory (24)" section
  of the Doctors screen and are not bookable, not searchable, and not on
  Home. A real doctor who completes a profile (`doctors/{uid}`) is also
  not surfaced in the Doctors screen, per the dashboard audit.
- `docs/SRS_V3_AUDIT.md` still says "Only 5 SAMPLE doctors (SRS target
  20+ … NOT met)" — stale since the 24-entry directory landed; see the
  documentation row below.

### Sound and motion

- Sound: `enum SoundEvent` in `lib/services/sound_service.dart` (387
  lines) defines 17 events mapped 1:1 to the 17 tracked WAVs in
  `assets/sounds/`, played for real via `audioplayers` (declared in
  pubspec), with per-category mute, quiet hours, volume, and sound
  profiles in settings. `docs/SOUND_INVENTORY.md` verifies all 17 files
  decode as valid non-silent PCM and that dispatch is asserted via a test
  seam for 6 events (tap, success, error, message, doctorReply,
  aiResponse), with `payment` covered only on a suppressed path; no
  real-device playback test exists. `docs/NOTIFICATIONS.md` is stale: it
  still claims playback uses `SystemSound` with "no audio plugin".
- Motion: `lib/design_system/motion.dart` (766 lines) provides VetMotion
  tokens with `MediaQuery.disableAnimations` (reduced-motion) support,
  AnimatedReveal, ScrollReveal, PressScale, Skeleton/SkeletonCard/
  SkeletonList, AnimatedCounter, AnimatedBadge, VetPageRoute (used by
  `main.dart` for every named route), VetHero, AnimatedProgressBar,
  AnimatedBarChart, and FadeSlideSwitcher. Usage outside `motion.dart`
  (grep line counts): PressScale 23, VetPageRoute 22, ScrollReveal 19,
  VetHero 14, Skeleton 11, AnimatedReveal 8, AnimatedCounter 4,
  AnimatedBadge 3, FadeSlideSwitcher 3, AnimatedBarChart 1,
  AnimatedProgressBar 0, VetMotion 0 — i.e. two public motion APIs are
  defined but never used by any screen, and motion coverage is
  concentrated in a subset of screens rather than uniform.

### Tests

- `test/` has 18 Dart test files plus 32 tracked PNGs under
  `test/failures/` (golden-test failure diffs for 8 screens — failure
  artefacts committed to Git, where they will go stale and bloat clones).
- Static declarations: 103 `test(`/`testWidgets(` call sites (42
  testWidgets, 61 test, across 18 groups). One declaration in
  `test/ui_screenshots_test.dart` is generated in a loop over 18 screens,
  so the expanded runtime count is 103 − 1 + 18 = 120, which reconciles
  with the "tests 120/120" claim in
  `docs/MASTER_REQUIREMENTS_TRACEABILITY.md`. That claim is therefore
  arithmetically consistent, but it was not re-run in this audit.
- The golden test writes/compares against `docs/ui-review/after/` (18
  tracked PNGs, 390×844) and loads the MaterialIcons font from a
  hardcoded `$HOME/workspace/.flutter-sdk/…` path, so it is not portable
  to a machine with a different SDK location (including CI, unless that
  path happens to exist there).
- There are no Firestore-rules tests, no Cloud Functions tests, no
  integration/device tests, and no two-account live isolation test in the
  repo.

### CI

- One workflow, `.github/workflows/flutter-ci.yml`, matrix
  ubuntu-latest + windows-latest, Flutter pinned to 3.47.5 stable.
  Steps: checkout, Windows unzip workaround, copy placeholder Firebase
  options, `flutter pub get`, `flutter analyze`, `flutter test
  --reporter expanded`, `flutter build web --release`.
- Push branch filter: `main`, `assignment-3-work`, `assignment-4-work`,
  `001-a3-interactive-flow`, `repair/complete-fix`. Pull-request branch
  filter: `main`, `assignment-3-work`, `assignment-4-work`,
  `repair/complete-fix` (note `001-a3-interactive-flow` is push-only).
  `workflow_dispatch` is also enabled. So this branch is covered for both
  push and PR — the earlier "CI does not run on the repair branch" gap is
  closed in the file; whether the latest run is green cannot be
  evidenced from the repo alone.
- CI does not build Android/iOS, does not deploy Hosting/Functions/
  rules, does not test rules or functions, and builds web against
  placeholder Firebase options, so a green CI run does not evidence a
  working Firebase-connected build.

### Demo/sample data scale

- `lib/data/demo_catalog.dart` (741 lines) generates 50 sample adoption
  pets and 50 sample store products deterministically; both are labelled
  sample in code and UI. Learning content is a bundled local list in
  `lib/data/learn_articles.dart` (143 lines) with one shared source note
  and review date, not per-article author/source/date.

## Matrix

| Requirement | Existing | Backend | Missing | Root cause | Correction | Verification | Status |
|---|---|---|---|---|---|---|---|
| Landing and visitor browsing (FR-001–005) | Landing, welcome, centred-logo auth screens; 34 named routes | None needed for landing | Public doctor/education browsing for visitors; directory and content routes redirect signed-out users to login | Auth gate applied to content routes before a public-browsing mode was built | Add read-only public routes for directory/articles or change the landing promise | Signed-out walkthrough of every named route | PARTIAL |
| Email auth and password reset (FR-001–005) | Login, signup, forgot-password via FirebaseAuthService; auth guard and validation tests | Firebase Auth email/password | Live sign-in evidence in this audit; no social providers (correctly not shown, FR-005) | Provider accounts for Google/Apple/Facebook not configured | Keep buttons hidden until providers are configured end-to-end | Two-account live sign-in/reset test on the deployed build | PASS |
| Role onboarding: owner, doctor, clinic, shelter, vendor (FR-001–005) | Signup offers only owner and doctor (UserRole has 2 values); clinic/shelter/vendor exist only as preview RoleDashboardScreen routes | Role stored as a Firestore field on users/{uid} | Clinic/shelter/vendor signup, approval, and real workspaces | Role model built for two roles first; slice-5 dashboards added as previews | Extend UserRole, signup, rules, and shell routing per role, or descope in SRS | Sign up as each role and confirm shell, rules, and data isolation | PARTIAL |
| Owner pets CRUD (FR-006–011) | Add/edit/detail/delete, photo pick/compress, search/filter, 5-tab owner shell | Firestore users/{uid}/pets with owner-only rules and validation | Live two-owner isolation evidence; photo storage is base64, not Storage | No Storage configured; live test accounts not exercised | Configure Storage or keep base64 with documented caps; run isolation test | Two live accounts attempting cross-reads/writes | PASS |
| Health records, vaccination, reminders (FR-012–017) | Health hub, guided check, vaccination status/records, reminders, timeline from real pets | Firestore pet documents and notifications subcollection | Doctor-approved certificate distinction, weight/growth/feeding trackers, secure medical-file vault | Trackers and vault were staged after the hub; no Storage for files | Add tracker models and a file vault, or record as staged scope | Create each record type and verify persistence and rules | PARTIAL |
| Care tools: medications, family sharing, emergency QR, lost and found, reviews (F-catalogue) | Slice-5 screens exist and are routed (/care-tools, /medications, /family-sharing, /emergency-qr, /lost-found, /reviews); QR via qr_flutter | Generic users/{uid}/slice5Records plus petShares, lostFoundPosts, appointmentReviews collections with rules | Per-feature data models and cross-user flows (e.g. a share recipient actually seeing the pet); local cache not partitioned per account | Built as one generic local-first record store to cover many features quickly | Promote each feature to a typed model with recipient-side reads; partition cache by uid | Two-account test per feature, including recipient view | PARTIAL |
| Doctor directory 20+ source-backed profiles (FR-018–023) | 24 unclaimed source-backed entries (Lahore 18, Karachi 5, Islamabad 1) in a Doctors-screen section; 5 sample doctors remain the bookable/searchable/Home dataset | Directory is bundled Dart data, not Firestore; doctors/{uid} exists for real profiles but is not listed | Claim/consent flow, bookability of real doctors, directory in search and Home, removal/correction process in-app | Directory added as reference data without a claim pipeline; sample catalogue never demoted | Build claim flow, surface verified doctors/{uid} in Doctors/search, label sample section as demo only | Claim a profile end-to-end and book it from an owner account | PARTIAL |
| Doctor verification and credentials (FR-018–023) | Credential upload card (size-capped base64), pendingVerification flag, rules block self-verifying | users/{uid} metadata mirror and doctors/{uid} verified flag | Admin review UI to approve/reject; credential file storage | Upload built before the review side; no Storage | Add admin verification queue with approve/reject and audit entry | Submit credentials, approve as admin, confirm badge and rules | PARTIAL |
| Booking and appointments (FR-024–029) | BookAppointmentScreen, my appointments, doctor confirm/decline/complete with Firestore writes in real mode | appointments collection, party-or-admin rules | Doctor-set availability, slot inventory, reschedule, cancel-confirmed, server-side double-booking lock | Booking built against fixed slots and sample doctors first | Availability model plus transactional slot reservation | Concurrent booking attempts for one slot; availability change reflected in booking | PARTIAL |
| Doctor dashboard (FR-024–029) | 6 tabs, real UID-scoped appointments/messages in doctor mode, labelled sample/demo modes; audit tally 2 PASS, 9 PARTIAL, 3 FAIL | appointments, legacy messages, slice5Records, doctors/{uid} | Patients list/detail, calendar grid, threaded messages, unified patient record, doctor settings | Dashboard grew around appointment cards; clinical records keyed by free-text patient name | Patient entity linked to appointments/pets; thread messages on conversations schema | Dashboard audit re-run section by section with a real doctor account | PARTIAL |
| Consultations, follow-ups, availability (FR-024–029) | No consultation workflow, no follow-up concept (0 grep hits), no availability settings; only static availability text on sample doctors | None | All three workflows | Post-visit and during-visit flows were never built; completing a case is a dead end | Design consult state on appointments, follow-up scheduling/reminders, availability editor | Complete an appointment and verify consult, follow-up, and slot effects | FAIL |
| AI assistant and guided triage (FR-030–039) | Persistent multi-conversation chat, guided triage, structured report, consent-gated sharing, red-flag escalation, non-diagnostic labelling | aiConversations and sharedReports in Firestore; provider calls from the client | Live provider by default, image/voice AI input, real quota management | No provider key configured server-side; fallback is rules-based and labelled | Finish the server proxy (next row) and remove client-key path for production | Live provider response with consent, quota, and failure fallbacks observed | PARTIAL |
| Secure AI backend proxy (SEC, FR-030–039) | functions/index.js verifies ID token, requires consent, reads secrets — then returns HTTP 501; ai_provider.dart still accepts keys via --dart-define in the client | Cloud Functions skeleton only; firebase.json has no functions section, so it is not deployable from this repo | Provider call implementation, deployment config, secret setup, client switch to proxy | Skeleton landed before secrets/deployment; client-key path kept for development | Implement provider call, add functions to firebase.json, set secrets, point client at proxy, drop dart-define keys from release builds | Deployed function returns a real completion; bundle contains no provider key | BLOCKED |
| Messaging (FR-040–048) | Owner 1-1 chat with read receipts and image attachments; doctor messages tab | Two schemas: conversations/{id}/messages (owner) and legacy top-level messages (doctor), which do not interoperate | One schema, doctor thread list with named senders and chosen reply target, document attachments | Doctor tab built on the earlier top-level collection and never migrated | Migrate doctor messaging to conversations schema with per-owner threads | Owner-to-doctor and doctor-to-owner messages in one thread, both directions | PARTIAL |
| Voice notes and attachments (FR-040–048) | record and audioplayers dependencies wired in chat; audio/images travel as capped base64 | Firestore documents only | Device-verified recording/playback, document attachments, Storage-backed media | No Storage; device testing not done | Move media to Storage with rules; test on physical Android/iOS | Record, send, and play a voice note between two devices | UNVERIFIED |
| Audio/video calls (FR-043) | CallScreen UI preview with local control state and timer, labelled not configured | No signaling provider (no WebRTC/Twilio/Agora dependency or config) | Real call placement, ringing, media, and call records | Signaling provider never selected or configured | Choose provider, add signaling backend and permissions, or remove call entry points | Two-device audio and video call, including decline and reconnect | FAIL |
| Notification center and settings (FR-040–048) | Inbox with unread badges and mark-all-read; per-category mute, quiet hours, sound profiles, volume | users/{uid}/notifications mirror with dedupe by event/message ID | Cross-user notification triggers for every event type; login/security alerts | Events wired per feature rather than from a central server trigger | Server-side triggers on appointments/messages/reports/orders | Trigger each event from a second account and observe inbox entry | PARTIAL |
| Push notifications FCM/APNs (FR-040–048) | firebase_messaging client wiring, token saved to users/{uid}.fcmTokens, foreground/background/opened handlers with dedupe | No sender: no Cloud Function or server sends FCM; web skipped (no VAPID key or firebase-messaging-sw.js in web/) | Sending path, web push, APNs key/capabilities, real-device delivery evidence | Client half built; server half and Apple setup pending owner accounts | Add sender function, VAPID + service worker, APNs key; test on physical devices | Foreground, background, and terminated delivery on Android and iPhone | UNVERIFIED |
| Adoption and Discover (FR-049–053) | Personalised Discover, favourites, demo inquiries; 50 sample pets with 50 distinct photos | adoptionInquiries per user; adoptionListings has rules but no client reads | Live shelter listings, application review, shelter-side management | No real shelter onboarded; catalogue is generated demo data, labelled | Onboard a shelter role with listing CRUD feeding Discover | Shelter publishes a pet; owner applies; shelter reviews | PARTIAL |
| Store, cart, orders (FR-054–060) | Search/category/sort, persistent cart, sandbox checkout, order history; 50 sample products | users/{uid}/orders; products collection has rules but no client reads; totals computed on the client | Live catalogue, vendor role, server-validated totals and stock | Demo catalogue and client checkout built before any vendor/backend | Server-side order validation; vendor catalogue management | Tampered-total order rejected by backend; vendor updates a product live | PARTIAL |
| Live payments (FR-060) | Sandbox checkout only, labelled | No payment gateway, webhook, or merchant account | Real payment capture, refunds, receipts, reconciliation | No merchant account or gateway selected | Select gateway, implement server-side payment intents and webhooks | End-to-end paid order with webhook confirmation and refund | BLOCKED |
| Global search and learning content (FR-061–065) | Search over sample doctors, products, articles, sample pets; bundled articles with a shared source note and review date | None (bundled data) | Search over the 24-entry directory, own pets, and reports; per-article author/source/date provenance | Search built against the sample datasets; articles compiled as one bundle | Index directory and user data; add per-article provenance fields | Search a directory doctor and an own pet by name | PARTIAL |
| Themes and design system (SRS §2, §12–13) | 4 themes with live preview and persistence, Manrope (5 weights), image-led cards, centred-logo auth | Preferences persisted locally and per user | 4K masters/asset metadata library; reference-lock inspection of design links unverified | Bundled photos are optimised derivatives; masters never added | Add asset metadata/masters or record the deviation as accepted | Theme persistence across restart and account switch; asset audit | PARTIAL |
| Sound system | 17 events, 17 tracked WAVs, real audioplayers playback, category mute/quiet hours/volume/profiles, settings screen | None needed | Dispatch assertions for 11 of 17 events; real-device playback evidence; docs/NOTIFICATIONS.md still claims SystemSound/no plugin | Inventory and tests landed after NOTIFICATIONS.md was written; device test never run | Assert dispatch for all events; correct NOTIFICATIONS.md; device playback check | Sound test suite plus heard playback on Android/iOS/web | PARTIAL |
| Motion system | motion.dart (766 lines): reveal/scroll-reveal, press scale, skeletons, counters, badges, page-route and hero transitions, reduced-motion support | None needed | AnimatedProgressBar and VetMotion unused by any screen (0 external references); uneven coverage across screens | API built ahead of adoption; some primitives never wired in | Wire in or remove unused primitives; audit each screen for motion/reduced-motion | Motion tests plus reduced-motion walkthrough of main screens | PARTIAL |
| Admin, audit, moderation (FR-066–070) | Admin dashboard gated by role=admin in rules; users/doctors/adoption/store/orders sections with labelled sample preview | Firestore role field; collection-group orders read for admin | Immutable audit log (0 grep hits for audit in lib/rules), shelter/vendor moderation, login alerts, credential review queue | Admin built as a read/preview surface before governance features | Audit-log collection written by backend, moderation queues per role | Perform an admin action and verify an immutable audit entry | PARTIAL |
| Data export and account deletion (FR-066–070) | Profile export of profile+pets as copied JSON; delete-account flow present | Firebase Auth user plus Firestore documents | Export completeness (messages, orders, reports, records), deletion of all subcollections and Auth user verification | Export scoped to profile and pets when added | Full-account export and cascading deletion, ideally server-side | Export a seeded account and diff contents; delete and verify nothing remains | PARTIAL |
| Security model (SEC-001–015) | Rules enforce owner isolation, no self-escalation to admin, no doctor self-verify, participant-only messaging, consent-gated reports (21 match blocks) | Firestore rules only; role is a document field, not custom claims | Custom claims/server-controlled roles, App Check, rate limiting, audit trail, penetration-test evidence, rules tests | Backend functions layer never completed, so rules carry the whole model | Claims via functions, App Check, rules unit tests in CI | Rules test suite covering escalation and cross-user cases | PARTIAL |
| Firebase project config and hosting | firebase.json: Firestore rules, FlutterFire config for vetaware-ai-a4 (android+web), Hosting SPA rewrite; local firebase_options.dart present but gitignored | Firebase project vetaware-ai-a4 | google-services.json absent, iOS GoogleService-Info.plist absent, no indexes/emulators config, fresh clone cannot build connected mobile apps | Client config deliberately kept out of Git without a documented regeneration path in-repo | Document or script config regeneration per platform; commit indexes if queries need them | Clean-clone build for web, Android, iOS following only repo docs | PARTIAL |
| Firebase Storage and media | Base64 images/voice/credentials in Firestore with size caps in rules | No firebase_storage dependency, no storage.rules, no storage section in firebase.json | Storage bucket rules, uploads, download URLs, media lifecycle | Storage never configured; base64 was the shortcut | Configure Storage with owner/participant rules and migrate media | Upload pet photo and credential; verify rules from a second account | FAIL |
| Cloud Functions backend (general) | One aiChat skeleton returning 501; 2 tracked files | Not deployable from this repo (no functions section in firebase.json); no push sender, payment, claims, or trigger functions | Deployable functions codebase covering AI proxy, push, claims, order validation | Functions started for AI only and stopped at the skeleton | Add functions config, implement and test each function, deploy | firebase deploy --only functions succeeds; each function exercised live | FAIL |
| Bundled assets vs pubspec | 92/92 asset files tracked and on disk; 3 bundled directories plus 5 font files; 50/50 distinct pet images | None needed | Duplicate photos under two names (kitten=pet_login, pet_signup=rabbit); CREDITS.md and app_icon.png bundled by directory glob; missing doc5.jpg in the sample set; test fixture references nonexistent pet_care_hero.png | Directory globbing and asset pruning without cleanup | Dedupe or rename duplicates, narrow asset globs, fix fixture path | Regenerated asset manifest with zero unexplained duplicates | PARTIAL |
| Documentation accuracy | SRS audit, traceability, directory sources, dashboard audit, sound inventory, asset manifest all present | None | SRS_V3_AUDIT.md is stale (says 5 sample doctors/no directory, no medication/family/QR/lost-found/reviews, no Cloud Functions, clinic/shelter/vendor not implemented — all superseded); NOTIFICATIONS.md stale on sound playback and screen name; MASTER_REQUIREMENTS_TRACEABILITY.md is 6 lines claiming broad PASS without per-requirement evidence; ASSET_MANIFEST.md generated at an earlier HEAD | Docs written per pass and not reconciled after later passes | Reconcile SRS audit and notifications doc against this matrix; expand traceability per requirement | Doc claims spot-checked against code at the same HEAD | FAIL |
| Tests | 18 test files; 103 static declarations expanding to 120 runtime tests (18-screen golden loop); sound, motion, slice-5, auth, flow coverage | None | 32 golden-failure PNGs tracked in test/failures; golden test hardcodes a $HOME/workspace/.flutter-sdk font path; no rules/functions/integration/device/two-account tests; 120/120 not re-run in this audit | Failure artefacts committed; test setup tuned to one machine | Gitignore test/failures, make font path portable, add rules and integration tests | Clean-clone flutter test green, including goldens, on a second machine | PARTIAL |
| CI workflow | flutter-ci.yml: ubuntu+windows, Flutter 3.47.5, analyze, test, build web; push covers main, assignment-3-work, assignment-4-work, 001-a3-interactive-flow, repair/complete-fix; PR covers the same minus 001-a3-interactive-flow; workflow_dispatch on | GitHub Actions | No Android/iOS build, no deploy, no rules/functions tests; web build uses placeholder Firebase options; latest run status not evidenced in repo | CI scoped to compile/test/web only | Add platform builds and rules tests; evidence a green run on this branch | Green CI run on repair/complete-fix at the audited HEAD | PARTIAL |
| Offline behaviour | OfflineCacheCard and local-first slice-5 store in SharedPreferences; demo data available offline | Firestore offline persistence not explicitly configured or evidenced | Defined offline read/write behaviour for pets, messages, appointments; cache partitioning per account | Local-first added for slice-5 only | Specify and test offline behaviour per feature; partition caches by uid | Airplane-mode walkthrough: read, write, reconnect, sync | PARTIAL |
| Accessibility and NFRs | Responsive screenshot tests at 390×844 (18 goldens), reduced-motion support, pagination in Discover | None | Device performance, accessibility (screen reader, contrast, text scaling), and offline evidence | NFR verification never scheduled | Accessibility and performance pass on real devices | TalkBack/VoiceOver walkthrough and frame-time profile | UNVERIFIED |
| Release builds APK/AAB/iOS | Web build in CI; platform folders for android/ios/macos/linux/windows present | Hosting config for web only | Android release build (google-services.json absent; traceability records Android SDK as blocker), iOS build/signing, store submission | Mobile config and SDK/signing not in place | Restore mobile Firebase config, build signed APK/AAB and iOS archive | Installable release builds verified on devices | BLOCKED |
| 80-feature catalogue F001–F080 | Implemented subset including timeline, reminders, patient queue, urgent guidance, personalised home, skeleton/empty states, consent-gated sharing, plus slice-5 care/clinical features | Mixed Firestore and local-first as above | Boarding/walking/training/insurance, subscriptions, voice AI, translation, clinic/shelter/vendor depth, and other staged items remain unbuilt | Catalogue is target scope across stages; later stages not started | Stage the remainder explicitly in SRS with owners and order | Per-feature traceability from F001 to F080 against code | PARTIAL |

## Summary counts

Matrix rows: 39. By status: PASS 2, PARTIAL 26, FAIL 5, BLOCKED 3,
UNVERIFIED 3. (PASS rows are email auth and owner pets CRUD, evidenced
in repo/tests; their live two-account verification is still listed as
outstanding in the Verification column.)

Headline discrepancies, in priority order:

1. The backend layer is the main gap: the only Cloud Function returns
   501 and is not deployable from `firebase.json`; there is no Storage,
   no push sender, no payment validation, no custom claims. Several
   PARTIAL/FAIL/BLOCKED rows trace back to this one root cause.
2. Real vs sample doctors: 24 source-backed unclaimed profiles exist but
   the 5 invented sample doctors still drive booking, Home, and search;
   a real registered doctor is not discoverable. The SRS audit still
   reports the pre-directory state.
3. Doctor workspace dead ends: consultations, follow-ups, and
   availability are FAIL; clinical records are unlinked free-text and
   the local cache is not partitioned per account (sample data can
   surface in a real workspace view).
4. Two messaging schemas that do not interoperate, and calls that are a
   labelled UI preview with no signaling.
5. Documentation drift: `SRS_V3_AUDIT.md` and `NOTIFICATIONS.md` describe
   an earlier build; traceability claims PASS in 6 lines without
   per-requirement evidence. This matrix is the reconciled record at
   HEAD `f4599d2` until those files are updated.
6. Repo hygiene: 32 golden-failure PNGs tracked, a hardcoded SDK path in
   the golden test, duplicate bundled photos, and mobile Firebase config
   absent from a fresh clone.
