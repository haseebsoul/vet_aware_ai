# VetAware AI — Baseline and Architecture

| Field | Value |
|---|---|
| Document | `docs/engineering/01-baseline-and-architecture.md` |
| Repair branch | `repair/complete-fix` |
| Baseline commit | `801da88` — tip of `origin/assignment-3-work` (merge of PR #7, Assignment 4 Firebase work) |
| Requirements source | SRS v2.0 (`VAAI-SRS-002`, 21 Dec 2026), which describes this branch tip, not the earlier A3 state |
| Firebase project | `vetaware-ai-a4` (Android + Web; Firestore `(default)`, region `asia-south1`) |
| Status | Baseline as inspected in source. This document describes what exists; `03-bug-register.md` describes what is broken. |

> Reading guide: §1–§3 state verified facts from the code at `801da88`. §4 records known
> contradictions between code, comments, README and SRS so nobody "fixes" the wrong source.
> Nothing in this document is a claim that live Firebase, deployed rules, or a hosted build
> were verified — CI and source inspection cannot prove those (see §7).

---

## 1. What the app is

VetAware AI is a Flutter pet-care app for a single owner account: email/password sign-in,
a per-account pet collection persisted in Cloud Firestore, pet add/edit/delete with a photo,
search, a five-tab shell (Home, My Pets, Check, Learn, Profile), a health-check screen, and
care-awareness content. There is **no custom backend, no AI/triage engine, and no Firebase
Storage** in this baseline — photos are compressed on-device and stored as Base64 inside the
pet document.

Platforms present in the tree: `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/`.
Only Android and Web are configured in `firebase.json` (`flutter.platforms`); the other
platform folders are stock Flutter scaffolding and are not a supported release target.

## 2. Stack and dependencies (`pubspec.yaml`)

- Package name `vet_aware_ai`, version `1.0.0+1`, Dart SDK `^3.13.4`, Material design on.
- Runtime dependencies: `firebase_core ^5.2.0`, `firebase_auth ^7.1.0`,
  `cloud_firestore ^7.2.0`, `image_picker ^1.2.4`, `image ^4.13.1`,
  `shared_preferences ^2.5.6`, and `cupertino_icons ^1.0.8` (**unused** — no
  `CupertinoIcons` reference anywhere in `lib/`; defect VA-023).
- Dev dependencies: `flutter_test`, `flutter_lints ^6.0.0` (`analysis_options.yaml`).
- Assets: `assets/images/` (14 images: hero/welcome/login/signup art, four sample pet
  photos, four tip photos, avatar, add-pet art).

## 3. Code architecture as built

Single-package, layer-by-folder, no state-management library. Screens call static service
classes directly; reactivity is `StreamBuilder` over Firestore snapshots plus local
`setState`.

```
lib/
  main.dart                  bootstrap + named-route table + auth guard
  models/pet.dart            Pet entity, toMap/fromMap/copyWith
  services/
    firebase_auth_service.dart   static wrapper over FirebaseAuth
    pet_repository.dart          singleton; all Firestore pet CRUD/search
    pet_image_service.dart       decode/orient/resize/JPEG size gate
    app_preferences.dart         UID-scoped last-search string (SharedPreferences)
  screens/                   11 files (see table below)
  widgets/                   app_button, app_text_field, bottom_nav_bar,
                             pet_card, vetaware_brand_mark
  theme/app_theme.dart       palette + ThemeData (screens also hardcode local palettes)
  firebase_options.dart      GENERATED, gitignored, absent from the repo (see §6)
```

### 3.1 Bootstrap and routing (`lib/main.dart`, 61 lines)

1. `WidgetsFlutterBinding.ensureInitialized()`.
2. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` — requires the
   generated `lib/firebase_options.dart`; the app does not compile from a clean clone
   until FlutterFire has been run (or CI's placeholder copied in).
3. `await FirebaseAuthService.authStateChanges.first` — waits for session restore before
   choosing the first route.
4. `AppPreferences.initialize()` — loads the signed-in user's last search query.
5. `initialRoute` is `/home` if `FirebaseAuthService.isSignedIn`, else `/welcome`.

Named routes: `/welcome`, `/login`, `/signup`, `/home`, `/pets`, `/check`, `/learn`,
`/profile` (the last five all build `MainShell` with `initialIndex` 0–4), and
`/pet-profile`. Protected routes go through `_protectedRoute`, which returns `LoginScreen`
when signed out. Two structural weaknesses live here and are registered as defects:
`/pet-profile` force-casts `settings.arguments as Pet` (VA-016, crashes on web deep link /
refresh), and the guard is evaluated once at route-build time, not reactively on sign-out
(VA-014).

`MainShell` (`lib/screens/main_shell.dart`) holds the five tabs in an `IndexedStack`, so
tab state survives switching, and owns the one shared `BottomNavBar` via `onTabSelected`.
Screens pushed *above* the shell (`PetProfileScreen`, `AddPetScreen`) render their own
`BottomNavBar` without a callback, which falls back to `pushReplacementNamed` — the
stack-duplication defect VA-012.

### 3.2 Screens

| File | Lines | Type | Real data? | Notes |
|---|---:|---|---|---|
| `welcome_screen.dart` | 382 | Stateless | n/a | Marketing hero; Get Started → `/login`. Fixed-height `Column` (VA-017). |
| `login_screen.dart` | 400 | Stateless + stateful sheet | Firebase Auth | Continue opens modal login sheet; social buttons are inert containers (VA-006). |
| `sign_up_screen.dart` | 349 | Stateful | Firebase Auth | Name/email/password/confirm, validated; success clears stack to `/home`. |
| `main_shell.dart` | 79 | Stateful | — | `IndexedStack` + shared bottom nav. |
| `home_screen.dart` | 886 | Stateless | **Mixed** | Pet count, "Your Pet Today" and My Pets rows stream real Firestore pets; greeting identity, Vaccines/Upcoming stats, notification bell and the entire Recommended Vets card are hardcoded/dead (VA-004, VA-005). |
| `my_pets_screen.dart` | 354 | Stateful | Firestore stream | Search (name/breed/notes, client-side filter), loading/empty/error states, add-pet entry. The most complete screen. |
| `add_pet_screen.dart` | 805 | Stateless + stateful sheet | Returns `Pet` | Add **and** edit form (name/breed/age/notes/photo). No species/gender/weight/vaccination input (VA-021, VA-022). |
| `pet_detail_screen.dart` | 843 | Stateless | **Mixed** | Name/breed/age/notes/photo real; gender, weight, vaccine history, lifestyle chips fabricated (VA-008, VA-009). Edit/delete via popup menu are real. |
| `check_screen.dart` | 595 | Stateless | **None** | Entirely static mock: fixed sample pets, pre-selected symptom/duration, dead Continue (VA-001, VA-002). Source comment admits "Visual only (Assignment 2)". |
| `pet_care_awareness_screen.dart` | 606 | Stateless | Static content | Learn tab; category chips and article rows have no tap handlers (VA-007). |
| `profile_screen.dart` | 255 | Stateless | Firebase Auth user | Real display name/email; four settings tiles are inert (VA-007); logout works but doesn't clear local state (VA-014). |

### 3.3 Services

- **`FirebaseAuthService`** (47 lines): static facade — `currentUser` (try/catch so widget
  tests without Firebase don't crash), `isSignedIn`, `authStateChanges`, `signIn`,
  `createAccount` (sets display name, reloads), `signOut`. Emails are trimmed/lowercased.
  No password reset, no email verification (SRS FR-AUTH-006/007 are PROPOSED).
- **`PetRepository`** (106 lines): singleton. Every operation resolves
  `users/{uid}/pets` from `FirebaseAuth.instance.currentUser` and throws `StateError` if
  signed out. `watchPets({searchQuery})` streams snapshots, maps to `Pet`, filters
  client-side on name/breed/notes (case-insensitive), sorts by name. `addPet` stamps
  `ownerUid`, `createdAt`, `updatedAt` (UTC ISO-8601 strings). `updatePet`/`deletePet`
  require a non-empty document ID. `getPetsOnce` and `findPetByName` exist but are unused
  by any screen.
- **`PetImageService`** (55 lines): decodes with `image`, bakes EXIF orientation, tries
  longest-side 1000→850→700→560 px × JPEG quality 72→60→48→38 until ≤ 560 KiB
  (`maxEncodedBytes`), else throws `FormatException`. The 560 KiB cap keeps Base64
  (~747 KiB) plus other fields under Firestore's 1 MiB document limit, and matches the
  `imageBase64.size() <= 770000` rule in `firestore.rules`.
- **`AppPreferences`** (38 lines): `SharedPreferencesAsync`, one key pattern
  `vetaware_last_pet_search_{uid}` plus an in-memory cache. `clearLastPetSearch` exists
  but is never called (VA-014).

### 3.4 Data model (`lib/models/pet.dart`, 81 lines)

`Pet { id?, name, breed, age:int, imagePath, isVaccinated:bool, notes, imageBytes? }`.
`toMap()` writes `name`, `nameLower`, `breed`, `breedLower`, `age`, `imagePath`,
`imageBase64` (nullable), `isVaccinated`, `notes`; the repository adds `ownerUid`,
`createdAt`, `updatedAt`. `fromMap` is tolerant of missing fields (defaults `''`/`0`/`false`).

What the model does **not** have — although the UI displays all of it — is species, gender,
weight, and vaccination records (VA-021). `isVaccinated` is a single boolean with no UI to
set it: the add/edit form preserves `existing?.isVaccinated ?? false`, so every pet created
in the app is permanently "Vaccination needed" (VA-022).

### 3.5 Firestore layout and rules

```
users/{uid}                 (document itself: owner read/write, currently unused by app)
users/{uid}/pets/{petId}    (the only collection the app reads/writes)
```

`firestore.rules` (rules_version 2): pet read/create/update/delete only when
`request.auth.uid == userId`; create/update additionally validate `ownerUid == userId`,
name 1–80 chars, breed ≤ 100, age int 0–100, `isVaccinated` bool, notes ≤ 2000,
`imageBase64` null or ≤ 770 000 chars; update cannot change `ownerUid`. Known gaps:
UI age range is 0–30 vs rules 0–100 (VA-025); extra fields are not rejected, so new model
fields would pass unvalidated until rules are extended (see
`05-security-and-firebase-setup.md` §5); the bare `users/{userId}` match grants full
read/write on that document.

### 3.6 Theme and widgets

`AppTheme` defines the botanical palette (oat `0xFFF6F3EA`, forest `0xFF183B2D`, emerald
`0xFF216B4C`, sage, honey, clay) plus compatibility aliases (`teal`, `darkText`, …).
In practice Home/Check/Detail/Learn each redeclare a near-identical local palette, so a
theme change does not propagate — cosmetic debt, not a defect. `PetCard` (357 lines,
staggered entrance animation, Hero image) and `BottomNavBar` (164 lines) are the real
shared widgets. `AppButton` and `AppTextField` are **dead code**: imported by no screen,
and `AppButton.onPressed` is hardcoded to `() {}` (VA-003).

### 3.7 Tests and CI

7 test files, 12 tests: app starts on Welcome, signed-out route guard, login/signup
validation, bottom-nav selection reporting, add-pet validation + return value, edit
prefill, Pet map round-trip, photo persistence/compression. No test covers Check, Learn,
Profile actions, duplicate-name pets, logout clearing, deep links, or small-screen layout —
which is exactly where the registered defects live.

`.github/workflows/flutter-ci.yml`: Ubuntu + Windows matrix, Flutter 3.47.5; copies
`tool/ci/firebase_options.dart` (placeholder values, compile-only) to
`lib/firebase_options.dart` if absent, then `flutter analyze`, `flutter test`,
`flutter build web --release`. Trigger branches: `main`, `assignment-3-work`,
`assignment-4-work`, `001-a3-interactive-flow` (push) — **`repair/complete-fix` is not in
the trigger list**, so pushes to the repair branch get no CI until the workflow is updated
or a PR targets a listed branch (VA-026).

## 4. Contradictions in the baseline (do not trust these sources)

| # | Contradiction | Truth (from code) |
|---|---|---|
| C-1 | `README.md` describes Assignment 3: in-memory `dummyPets`, five starter pets, data resets on restart, no Firebase. | There is no `lib/data/dummy_pets.dart`; pets persist in Firestore per account. README is stale (VA-027). |
| C-2 | `login_screen.dart` comment: "session-local demo account… not remote authentication". | The sheet calls `FirebaseAuthService.signIn` (real Firebase Auth). Comment is stale. |
| C-3 | `check_screen.dart` header: "the core health check feature… Visual only (Assignment 2)". | Still visual-only at `801da88`; there is no triage logic, and SRS marks FR-CHECK-002…005 PROPOSED/P0-gated. |
| C-4 | `pet_detail_screen.dart` header: "polished, no bugs". | It fabricates gender/weight/vaccines/lifestyle for every pet (VA-008/VA-009). |
| C-5 | Branch named `assignment-3-work` contains merged Assignment 4 work. | SRS v2.0 explicitly describes the tip `801da88`; treat branch name as historical. |
| C-6 | App display name: `MaterialApp.title` is "VetAware AI" but Android `android:label`, iOS `CFBundleDisplayName` and web `<title>`/manifest say `vet_aware_ai`. | Package name leaked into user-visible labels (VA-024). |
| C-7 | Age limits: form 0–30, rules 0–100, SRS flags it OPEN/P0. | Unresolved product decision; repair must pick one and align form + rules + tests (VA-025). |

## 5. Repository hygiene at baseline

Tracked in Git and should not be (VA-023): `.sprint3_backup_20261027_133643/` (3 stale
screen copies, ~65 KB), `flutter_01.png` (0 bytes), `android/app/src/main/main.dart`
(a stray early Flutter entrypoint referencing non-existent relative imports — it is not
compiled, Android builds from `MainActivity`, but it confuses every reader and tool).
`specs/001…004` and `docs/ASSIGNMENT_4_*.md` are legitimate project history.

## 6. Configuration that is deliberately absent

`.gitignore` excludes `lib/firebase_options.dart` and `android/app/google-services.json`;
both are generated per-machine by FlutterFire against project `vetaware-ai-a4` and must
never be committed (policy and steps: `05-security-and-firebase-setup.md`).
`firebase.json` currently contains only the Firestore rules pointer and FlutterFire
platform metadata — **there is no `hosting` block**, so `firebase deploy --only hosting`
will fail until one is added (VA-028).

## 7. What this baseline does not prove

- That the deployed Firestore rules match `firestore.rules` in the repo.
- That Email/Password auth is enabled, or that any account exists, in `vetaware-ai-a4`.
- That a hosted web build exists or that deep links work (they currently crash, VA-016).
- Anything clinical: the Check screen collects nothing and concludes nothing. Any repair
  that adds symptom collection must stay non-diagnostic until a veterinary-reviewed rule
  set exists (SRS FR-CHECK-003…005).

## 8. Repair target architecture (summary)

The repair keeps this architecture — same layers, same Firestore layout, same route names —
and fixes behaviour inside it: stateful Check flow over real pets, real identity/stats on
Home, model extended with species/gender/weight/vaccination records, single-stack
navigation, honest empty states instead of fabricated data. Sequencing and traceability:
`04-implementation-plan-and-traceability.md`. Defects: `03-bug-register.md`. Feature-level
status: `02-feature-inventory-and-requirements.md`.
