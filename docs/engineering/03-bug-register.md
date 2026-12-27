# VetAware AI — Bug Register

| Field | Value |
|---|---|
| Document | `docs/engineering/03-bug-register.md` |
| Baseline | `801da88` (`repair/complete-fix`); line numbers refer to that tree |
| Severity | **S1** crash / data-integrity / misleading medical info · **S2** broken flow or dead primary control · **S3** dead secondary control, layout, hygiene |
| Status | All defects OPEN at baseline. Fix + regression test are the repair contract; traceability in `04-…` §4. |

Each entry: **File** (primary location) · **Severity** · **Symptom** · **Root cause** ·
**Fix** · **Regression test** (the test that must exist and pass before the defect is
closed; widget tests unless stated).

---

## Dead controls and static screens

### VA-001 — Health Check "Continue" does nothing
- **File:** `lib/screens/check_screen.dart:393` · **Severity:** S2
- **Symptom:** Tapping Continue on the Check tab has no effect; the flow cannot advance.
- **Root cause:** `onPressed: () {}` left from the Assignment-2 visual mock; no step state exists.
- **Fix:** Implement the multi-step intake (pet → symptoms → duration → photo → summary);
  Continue validates the current step and advances; final step shows a prepare-for-vet
  summary with escalation copy, no diagnosis.
- **Regression test:** Widget test pumps Check with a fake pet list, selects pet+symptom,
  taps Continue, expects step 2; Continue with no symptom selected shows validation and
  stays on step 1.

### VA-002 — Check screen is fully static with sample pets
- **File:** `lib/screens/check_screen.dart` (whole file; pets at :164–179, pre-selected
  symptom :241, duration :295) · **Severity:** S1 (misleading) / S2
- **Symptom:** Every user — including one with zero pets — sees Luna/Bella/Max/Coco,
  "Is Luna experiencing…", a pre-ticked symptom and duration; pet pills, symptom rows,
  duration chips, photo row, back and Close are all inert. "Step 1 of 3 / 33%" is constant.
- **Root cause:** `StatelessWidget` mock never wired to `PetRepository` or local state;
  header comment still says "Visual only (Assignment 2)".
- **Fix:** Stateful screen streaming the signed-in user's pets; selectable pet/symptoms/
  duration; working back/Close (return to Home tab); real progress; empty state routing to
  Add Pet when no pets exist; optional photo via existing picker/compression.
- **Regression test:** With two fake pets, only those names render (no Luna unless owned);
  tapping a symptom toggles its selected state; empty pet list shows empty state and no
  Continue; back/Close leave the flow.

### VA-003 — `AppButton` is dead code with a hardcoded no-op
- **File:** `lib/widgets/app_button.dart:15` (also `app_text_field.dart`, unused) · **Severity:** S3
- **Symptom:** The "reusable" button ignores taps; in fact no screen imports `AppButton`
  or `AppTextField` at all, so the shared-widget layer is fictional.
- **Root cause:** Assignment-2 placeholder (`onPressed: () {}`, comment admits it) never
  given a callback parameter and never adopted.
- **Fix:** Either give `AppButton` a required `onPressed` (nullable = disabled) and adopt
  it where the pill style is used, or delete both widgets. No widget may ship with a
  hardcoded empty handler.
- **Regression test:** If kept: widget test taps `AppButton` and asserts the callback
  fires, and that `onPressed: null` renders disabled. If deleted: `flutter analyze` clean
  and grep shows no references.

### VA-004 — Home greeting, avatar and stats are hardcoded
- **File:** `lib/screens/home_screen.dart:69` (`Morning, Haseeb 👋`), stats at :150–155
  (`4 Vaccines`, `2 Upcoming`), avatar asset :138 · **Severity:** S2
- **Symptom:** Every account is greeted as "Haseeb" in the morning regardless of time;
  Vaccines/Upcoming counts never change with the user's data.
- **Root cause:** Identity/stats were mock constants; only the pet count and pet rows were
  later wired to Firestore, leaving a half-real header.
- **Fix:** Greeting from `FirebaseAuthService.currentUser.displayName` (fallback "there")
  and time-of-day; avatar from account/photo or initials; Vaccines = derived from real
  vaccination records (VA-021) or removed; Upcoming removed until reminders exist.
- **Regression test:** Pump Home with a fake user "Ayesha" and 1 vaccinated pet: greeting
  contains "Ayesha", never "Haseeb"; stats match the fake data; zero pets ⇒ zeros/empty
  state, not 4/2.

### VA-005 — Home vet card, Book Appointment, bell and "See all" are dead/invented
- **File:** `lib/screens/home_screen.dart:532` (Book), vet card :340–560, bell :96–129,
  `_sectionHeader('Recommended Vets', 'See all')` with no callback · **Severity:** S2
- **Symptom:** An invented vet (name, 4.9 rating, clinic, 2.3 km, hours) is presented as
  real; Book Appointment, notification bell (with unread dot) and See-all do nothing.
- **Root cause:** Static marketing card from the mock phase; no provider data source or
  booking feature exists (SRS FR-APT-* PROPOSED).
- **Fix:** Remove the card, bell dot and See-all until a verified provider source exists —
  or replace with an honest "Find a vet" entry that opens real content. Do not keep a
  fake bookable provider.
- **Regression test:** Home widget test asserts no "Book Appointment"/invented vet text is
  present (or, if replaced, that tapping it navigates); no inert `InkWell`/`onPressed: () {}`
  remains in the file (grep gate in CI review).

### VA-006 — Login social buttons are inert
- **File:** `lib/screens/login_screen.dart:206–219`, `_socialButton` :337–358 · **Severity:** S3
- **Symptom:** Google/Facebook/Apple circles look tappable, do nothing; no social provider
  is configured in Firebase.
- **Root cause:** Decorative containers from the design mock.
- **Fix:** Remove the row and "Or continue with email" divider, or implement a real provider
  end-to-end (Firebase console + platform config). Removal is the repair default.
- **Regression test:** Login sheet test asserts email/password sign-in still works and no
  social buttons render (or, if implemented, tapping starts the provider flow).

### VA-007 — Learn and Profile controls are dead
- **File:** `lib/screens/pet_care_awareness_screen.dart` (chips :230–238, articles
  :411–440, featured card), `lib/screens/profile_screen.dart:137–157` (`_settingsTile`
  has no `onTap`) · **Severity:** S2
- **Symptom:** Category chips don't filter, articles don't open, "2.1k views" is invented;
  Profile's Personal Information / My Pets / Notifications / Help & Support tiles (with
  chevrons) do nothing.
- **Root cause:** Both screens are stateless presentation; no content model, no destinations.
- **Fix:** Learn: local article catalogue with category filtering + article detail pages
  with real copy, no invented metrics. Profile: My Pets switches to Pets tab; Personal
  Information edits display name; Notifications/Help open real pages or are removed.
- **Regression test:** Tapping "Health" chip filters the list to health articles; tapping an
  article opens its detail with matching title; each profile tile navigates or is absent.

### VA-010 — Pet-detail switcher pill looks tappable, is inert
- **File:** `lib/screens/pet_detail_screen.dart:122–164` · **Severity:** S3
- **Symptom:** Top-bar pill with pet photo, name and dropdown chevron does nothing.
- **Root cause:** Decorative container; no pet-switching logic.
- **Fix:** Implement switching (menu of the user's pets → replace detail) or remove the
  chevron/pill.
- **Regression test:** With two pets, tapping the pill lists both; selecting the other
  shows that pet's detail. (Or assert pill absent.)

## Fabricated pet data

### VA-008 — Gender and weight are constant for every pet
- **File:** `lib/screens/pet_detail_screen.dart:299` (`Female`), `:303` (`4.2 kg`) · **Severity:** S1
- **Symptom:** A male 30 kg dog is shown as Female, 4.2 kg.
- **Root cause:** `Pet` model has no gender/weight fields (VA-021); chips were filled with
  mock literals.
- **Fix:** Add fields end-to-end (model → form → Firestore → rules); detail shows real
  values or "Not recorded" for legacy pets.
- **Regression test:** Detail for a pet with gender Male/weight 30 shows those values;
  legacy pet without fields shows "Not recorded", never Female/4.2 kg.

### VA-009 — Vaccination history and lifestyle are fabricated
- **File:** `lib/screens/pet_detail_screen.dart:376–480` (Up to Date, 2 of 3, 67%, Rabies
  23 Jun 2023, FVRCP 12 Jun 2023, Booster 24 Aug 2026), lifestyle chips :509–545 · **Severity:** S1
- **Symptom:** Every pet — including a newly added unvaccinated one — displays the same
  completed vaccine history and temperament. This can mislead real care decisions.
- **Root cause:** No vaccination-record model (VA-021); mock card never replaced.
- **Fix:** Vaccination records stored per pet (type, date, next-due, notes); card derives
  progress/dates from records; no records ⇒ honest empty state + add-record action;
  lifestyle chips removed or driven by stored traits.
- **Regression test:** Pet with no records shows empty state and none of the old literals;
  pet with two records shows exactly those, with correct counts; `isVaccinated=false` pet
  never shows "Up to Date".

### VA-021 — Model missing species, gender, weight, vaccination records
- **File:** `lib/models/pet.dart`, `lib/screens/add_pet_screen.dart`,
  `firestore.rules` `validPet()` · **Severity:** S1 (enables VA-008/009)
- **Symptom:** UI promises attributes the data layer cannot store; species isn't captured
  anywhere (breed free-text only).
- **Root cause:** A3-era minimal entity never extended when detail UI was designed.
- **Fix:** Extend `Pet` with `species`, `gender`, `weightKg` (nullable for legacy docs) and
  vaccination records (embedded list or subcollection — decide in plan §2); form inputs
  with validation; `fromMap` defaults for old documents; rules validate new fields and
  reject unknown shapes; existing documents keep working without migration.
- **Regression test:** Model round-trip test incl. new fields and legacy map without them;
  form test saves species/gender/weight; rules emulator test accepts valid new doc and
  rejects wrong-typed weight/gender.

### VA-022 — `isVaccinated` can never be set
- **File:** `lib/screens/add_pet_screen.dart:476`
  (`isVaccinated: existing?.isVaccinated ?? false`) · **Severity:** S2
- **Symptom:** Every pet created in-app is permanently "Vaccination needed" on Home/list;
  editing cannot change it.
- **Root cause:** Form has no vaccination control; save path preserves/forces the flag.
- **Fix:** Vaccination section in the form (records per VA-021; derive `isVaccinated` or
  replace it); editing updates it.
- **Regression test:** Create pet with a vaccination record ⇒ list/Home show vaccinated
  state; remove records ⇒ state flips back.

## Crashes and navigation

### VA-011 — Duplicate pet names crash Hero animation
- **File:** `lib/widgets/pet_card.dart:157` and `lib/screens/pet_detail_screen.dart:186`
  (`tag: 'pet-${name}'`) · **Severity:** S1
- **Symptom:** Two pets with the same name (e.g. two "Max") in My Pets throw
  "multiple heroes share the same tag" and break navigation/animation.
- **Root cause:** Hero tag keyed by non-unique display name instead of document ID.
- **Fix:** Tag by `pet.id` (fallback: unique object identity for unsaved pets) in both
  card and detail; pass the ID into `PetCard`.
- **Regression test:** Widget test with two same-named pets (different IDs) pumps the list
  and opens one detail without exception.

### VA-012 — Bottom nav on pushed screens duplicates the shell (stack bug)
- **File:** `lib/widgets/bottom_nav_bar.dart:20–32` fallback `pushReplacementNamed`;
  used without callback in `pet_detail_screen.dart:624`, `add_pet_screen.dart:277` · **Severity:** S2
- **Symptom:** From Pet Detail, tapping Pets replaces detail with a *new* `MainShell`;
  Back then reveals the original shell. Repeated detail→tab cycles stack shells, lose tab
  state, and Back behaviour becomes unpredictable.
- **Root cause:** `BottomNavBar` has two modes; pushed screens use route-replacement mode
  instead of returning to the existing shell and selecting the tab.
- **Fix:** Single navigation model: pushed screens pop to the shell and request a tab
  (e.g. callback/result or shell-level controller), or don't render a bottom bar. Remove
  the `pushReplacementNamed` fallback.
- **Regression test:** Navigate Home → pet detail → tap Learn ⇒ Learn tab of the *same*
  shell is shown and Back does not resurrect a duplicate shell/detail (assert route stack
  depth / single `MainShell` in tree).

### VA-013 — Login leaves Welcome under Home (back-stack bug)
- **File:** `lib/screens/login_screen.dart:130–132` (`pop` sheet +
  `pushReplacementNamed('/home')`); entry `welcome_screen.dart:262` `pushNamed('/login')` · **Severity:** S2
- **Symptom:** After signing in, system Back from Home returns to Welcome while still
  signed in; from there Get Started loops into Login again.
- **Root cause:** Replacement only swaps the Login route; the Welcome route beneath survives.
  (Sign-up does it correctly with `pushNamedAndRemoveUntil`.)
- **Fix:** On sign-in success use `pushNamedAndRemoveUntil('/home', (_) => false)` like
  sign-up; same for any post-auth transition.
- **Regression test:** Widget/integration test: Welcome → Login → sign in (fake auth) ⇒
  Home shown and `Navigator.canPop` is false.

### VA-014 — Logout doesn't clear local state and can fail silently
- **File:** `lib/screens/profile_screen.dart:173–183`;
  `lib/services/app_preferences.dart:34` (`clearLastPetSearch` never called) · **Severity:** S2
- **Symptom:** Logout signs out and clears routes, but the in-memory last-search query and
  its persisted per-UID value survive; if `signOut()` throws, the future is unhandled and
  the user stays on Profile with no message. No confirmation step.
- **Root cause:** `.then` chain with no `catchError`, no preference clearing, no busy state.
- **Fix:** Await sign-out with try/catch + error SnackBar; clear in-memory search state
  (keep or clear persisted value by policy — decide and document; default: clear both on
  explicit logout); disable button while in flight.
- **Regression test:** Fake auth sign-out success ⇒ Welcome shown and
  `AppPreferences.lastSearchQuery == ''`; sign-out failure ⇒ still on Profile with error
  message, no unhandled exception.

### VA-015 — Auth guard is one-shot; repository throws after sign-out
- **File:** `lib/main.dart:52–61` (`_protectedRoute`), `lib/services/pet_repository.dart:15–24`
  (`_userPets` throws `StateError`) · **Severity:** S2
- **Symptom:** If the session ends while the shell is mounted (logout elsewhere, token
  revocation), protected screens stay visible and Home/My Pets rebuilds call
  `watchPets()` synchronously in `build`, throwing instead of showing a signed-out state.
- **Root cause:** Guard evaluated once at route creation; no `authStateChanges` listener
  driving navigation; repository signals auth loss by throwing in a getter used by `build`.
- **Fix:** Root-level auth-state gate (stream-driven route selection); repository streams
  emit a signed-out error/empty state rather than throwing during build.
- **Regression test:** Pump app signed-in, emit signed-out auth event ⇒ Welcome/Login
  shown, no exception; Home with signed-out repository shows signed-out/empty state.

### VA-016 — Web deep link / refresh on `/pet-profile` crashes
- **File:** `lib/main.dart:56–60` (`settings.arguments as Pet`) · **Severity:** S1
- **Symptom:** Refreshing or directly opening the pet-profile URL on web (or any navigation
  without arguments) throws a cast error — red screen instead of a pet or a redirect.
- **Root cause:** Route assumes an in-memory `Pet` argument; URLs carry no pet ID and there
  is no null check or `onUnknownRoute`.
- **Fix:** Address pets by ID (`/pet-profile/{id}` or query), load from repository, handle
  missing/unknown ID with a not-found state + route back to My Pets; add `onUnknownRoute`.
- **Regression test:** Widget test pushes `/pet-profile` with no arguments and with an
  unknown ID ⇒ no exception, graceful state; valid ID loads the pet.

## Layout overflow

### VA-017 — Welcome overflows on short screens / large text
- **File:** `lib/screens/welcome_screen.dart` (fixed `Column` + `Spacer`, 32 pt headline
  rows, no scroll) · **Severity:** S3
- **Symptom:** RenderFlex overflow stripes on small-height devices, landscape, or 1.3×+
  text scaling.
- **Root cause:** Non-scrollable column with fixed font sizes and pill rows.
- **Fix:** Scrollable/flexible layout (`LayoutBuilder` + `SingleChildScrollView` with
  min-height constraint), scalable headline (`FittedBox`/responsive sizes).
- **Regression test:** Pump Welcome at 320×568 and textScale 1.3 ⇒ `tester.takeException()`
  is null.

### VA-018 — Login overflows / sheet clipped on small screens
- **File:** `lib/screens/login_screen.dart` (full-bleed image + fixed bottom button; sheet
  content) · **Severity:** S3
- **Symptom:** On short screens or with keyboard open, sheet content and the Continue
  button crowd/clip; large text overflows the sheet rows.
- **Root cause:** Fixed positioning and fixed-size rows; sheet relies on scroll view inside
  a shrink-wrapped column.
- **Fix:** Safe-area + scrollable sheet with max-height, keyboard-aware padding verified,
  flexible social row (or removed per VA-006).
- **Regression test:** Pump Login + open sheet at 320×568, textScale 1.3, simulated
  keyboard inset ⇒ no exception, Sign In button reachable by scrolling.

### VA-019 — Pet detail top bar overflows with long names
- **File:** `lib/screens/pet_detail_screen.dart:51–166` (back + title + popup + switcher
  pill with unbounded `Text(pet.name)`) · **Severity:** S3
- **Symptom:** Long pet name (rules allow 80 chars) overflows the top row on narrow screens.
- **Root cause:** Switcher pill name has no `Flexible`/ellipsis; row has four fixed items.
- **Fix:** Constrain pill width, ellipsis the name, or drop the pill (VA-010); audit hero
  name/breed text similarly.
- **Regression test:** Detail with an 80-char name at 320 px width ⇒ no exception.

## Validation, data and error handling

### VA-020 — Form validation doesn't mirror Firestore limits
- **File:** `lib/screens/add_pet_screen.dart:651–690` vs `firestore.rules` `validPet()` · **Severity:** S3
- **Symptom:** Name > 80 or breed > 100 chars passes the form, then Firestore rejects the
  write; user sees a raw exception (VA-029) and loses the save.
- **Root cause:** Length limits exist only in rules; form checks non-empty only.
- **Fix:** Mirror limits in validators (with counters/`maxLength`), single source of truth
  documented in `04-…`.
- **Regression test:** Entering 81-char name shows inline error and Save does not call the
  repository.

### VA-025 — Age range disagreement: UI 0–30 vs rules 0–100
- **File:** `lib/screens/add_pet_screen.dart:677–681`, `firestore.rules` (`age <= 100`) · **Severity:** S2
- **Symptom:** A 31-year-old pet (e.g. tortoise/parrot) is rejected by UI but allowed by
  backend; SRS flags this OPEN/P0. Editing a doc created outside the app with age > 30 is
  impossible in-app.
- **Root cause:** Limits set independently in A3 form and A4 rules; never reconciled.
- **Fix:** Product decision (recommend 0–100 to match rules and long-lived species, or keep
  0–30 and tighten rules); align form, rules, hint text, tests, SRS.
- **Regression test:** Boundary tests at min/max in form validator and rules emulator agree
  (max accepted, max+1 rejected in both).

### VA-029 — Raw exceptions shown to users
- **File:** `my_pets_screen.dart` (`Could not save… ($error)`), `pet_detail_screen.dart:650,692` · **Severity:** S3
- **Symptom:** SnackBars expose raw Firestore/exception text, including internal paths/codes.
- **Root cause:** `$error` interpolation as a debugging shortcut.
- **Fix:** Map failures to owner-readable messages (offline, permission, validation);
  log details via `debugPrint`/crash reporting only.
- **Regression test:** Repository throws a sentinel error ⇒ SnackBar shows friendly text
  and does not contain the sentinel/internal string.

## Hygiene, config and docs

### VA-023 — Repo hygiene and unused dependency
- **File:** `.sprint3_backup_20261027_133643/` (3 tracked stale screens), `flutter_01.png`
  (0 bytes, tracked), `android/app/src/main/main.dart` (stray entrypoint with broken
  relative imports), `pubspec.yaml` (`cupertino_icons` unused) · **Severity:** S3
- **Symptom:** Dead copies confuse search/review; stray `main.dart` looks like an entrypoint;
  unused dependency bloats builds.
- **Root cause:** Backup/artefact files committed during sprints; template dependency kept.
- **Fix:** `git rm` the three paths (history preserves them), remove `cupertino_icons`
  (or use it), add ignore entries if needed.
- **Regression test:** `git ls-files` contains none of the paths; `flutter analyze`/`test`
  still pass after dependency removal.

### VA-024 — App label is `vet_aware_ai`, not "VetAware AI"
- **File:** `android/app/src/main/AndroidManifest.xml:6` (`android:label`),
  `ios/Runner/Info.plist` (display name), `web/index.html` (`<title>`, apple title),
  `web/manifest.json` · **Severity:** S3
- **Symptom:** Installed app and browser tab show the package name.
- **Root cause:** Flutter template defaults never updated (`MaterialApp.title` was).
- **Fix:** Set all user-visible labels to `VetAware AI`; keep package/application ID
  unchanged (`com.example.vet_aware_ai` — changing it would break Firebase Android config).
- **Regression test:** Grep gate: no `vet_aware_ai` in label/title fields; web build title
  verified in `build/web/index.html`.

### VA-026 — CI doesn't run on the repair branch
- **File:** `.github/workflows/flutter-ci.yml` (push branches: `main`,
  `assignment-3-work`, `assignment-4-work`, `001-a3-interactive-flow`) · **Severity:** S3
- **Symptom:** Pushes to `repair/complete-fix` get no analyze/test/build signal.
- **Root cause:** Trigger list predates the repair branch.
- **Fix:** Add `repair/complete-fix` (and consider `repair/**`) to push/PR triggers.
- **Regression test:** Push to the branch produces a CI run (verify in Actions); workflow
  YAML still valid.

### VA-027 — README and comments describe the wrong app
- **File:** `README.md` (A3 in-memory/dummyPets/reset-on-restart), stale comments in
  `login_screen.dart:76–78`, `check_screen.dart:3–6`, `pet_detail_screen.dart:7` · **Severity:** S3
- **Symptom:** New readers (and markers) are told data is in-memory and auth is a demo;
  contradicts SRS v2.0 and the code.
- **Root cause:** Docs not updated when A4 Firebase work merged.
- **Fix:** Rewrite README for the Firebase app (setup pointer to
  `05-security-and-firebase-setup.md`, features, verify commands); delete/correct stale
  comments as their screens are repaired.
- **Regression test:** Review checklist — README contains no `dummyPets`/in-memory claims;
  grep for "demo account"/"Visual only"/"no bugs" returns nothing.

### VA-028 — No Firebase Hosting configuration
- **File:** `firebase.json` (only `firestore` + `flutter` blocks) · **Severity:** S2
- **Symptom:** `firebase deploy --only hosting` fails / has nothing to deploy; the web app
  cannot be published or deep-linked (compounds VA-016).
- **Root cause:** Hosting was never set up; only rules + FlutterFire metadata exist.
- **Fix:** Add `hosting` block (`public: build/web`, SPA rewrite `** → /index.html`,
  sensible cache headers); document deploy in `05-…`.
- **Regression test:** `flutter build web --release` then `firebase deploy --only hosting`
  (owner's account) serves the app; refreshing a deep link returns the SPA, not 404.

---

## Summary counts

| Severity | Defects |
|---|---|
| S1 | VA-002, VA-008, VA-009, VA-011, VA-016, VA-021 |
| S2 | VA-001, VA-004, VA-005, VA-007, VA-012, VA-013, VA-014, VA-015, VA-022, VA-025, VA-028 |
| S3 | VA-003, VA-006, VA-010, VA-017, VA-018, VA-019, VA-020, VA-023, VA-024, VA-026, VA-027, VA-029 |

Total: 29 defects. No defect is closed by a code change alone — each requires its
regression test above to exist and pass (see `04-implementation-plan-and-traceability.md`).
