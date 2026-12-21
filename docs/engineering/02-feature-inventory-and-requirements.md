# VetAware AI — Feature Inventory and Requirements

| Field | Value |
|---|---|
| Document | `docs/engineering/02-feature-inventory-and-requirements.md` |
| Baseline | `801da88` on `repair/complete-fix` |
| Requirements source | SRS v2.0 Appendix G (77 IDs: FR-*, DATA-*, SEC-*); statuses CURRENT / PARTIAL / PROPOSED / OPEN |
| Companion docs | Architecture `01-…`, defects `03-bug-register.md`, plan/traceability `04-…`, security/setup `05-…` |

Status vocabulary used below, judged from the code (not from comments or README):

- **Works** — end-to-end functional against Firebase at baseline.
- **Partial** — real core, but dead controls, fabricated values, or missing states.
- **Mock** — renders only; no state, no data, no outcome.
- **Missing** — required by SRS or implied by UI, absent from code.

---

## 1. Feature inventory

### 1.1 Bootstrap, session, routing — **Partial**

| Capability | Evidence | Gap |
|---|---|---|
| Firebase init before UI; wait for auth restore; initial route by session | `lib/main.dart` | — |
| Protected routes redirect signed-out users to Login | `_protectedRoute` | Guard is one-shot, not reactive to later sign-out (VA-014) |
| Five-tab shell with retained tab state | `main_shell.dart` `IndexedStack` | Pushed screens duplicate the shell via bottom nav (VA-012) |
| Pet detail by named route with `Pet` argument | `/pet-profile` | Force-cast crashes without argument — web refresh/deep link (VA-016) |
| Back behaviour after login | `login_screen.dart` | Welcome stays under Home; Back returns to Welcome while signed in (VA-013) |

Requirements: FR-BOOT-001…004, FR-NAV-001…005 — all CURRENT in SRS; VA-012/013/016 are
regressions against FR-NAV-004/005 in edge cases the SRS test plan didn't cover.

### 1.2 Authentication — **Works (core), Partial (edges)**

| Capability | Evidence | Gap |
|---|---|---|
| Sign up: name/email/password/confirm, validation, display-name set, stack cleared to `/home` | `sign_up_screen.dart`, `FirebaseAuthService.createAccount` | — |
| Sign in: validated sheet, mapped `FirebaseAuthException` messages, loading state | `login_screen.dart` `_LoginSheet` | Back-stack (VA-013); stale "demo account" comment |
| Social sign-in buttons (Google/Facebook/Apple) | Rendered as plain `Container`s | **Dead** — no tap handler, no provider configured (VA-006). Remove or implement; do not ship inert. |
| Sign out from Profile | `profile_screen.dart` | Doesn't clear search preference/in-memory state; no error handling or confirmation (VA-014) |
| Password reset / email verification | — | **Missing**; SRS FR-AUTH-006/007 PROPOSED (P2). Repair should add reset at minimum — a locked-out owner currently has no recovery path. |
| Password policy | ≥ 8 chars in UI validators | Firebase default is 6; UI is stricter, fine. No visibility toggle on password fields. |

Requirements: FR-AUTH-001…005 CURRENT; FR-AUTH-006/007 PROPOSED.

### 1.3 Home dashboard — **Partial**

Real: pet count stat, "Your Pet Today" card (first pet by name order) and up-to-4 My Pets
rows, all from `PetRepository.watchPets()` with loading/error/empty states; View-all
switches to Pets tab; pet rows open detail.

Fabricated or dead (VA-004, VA-005):

- Greeting is the literal string `Morning, Haseeb 👋` for every user and every time of day;
  avatar is a bundled asset, not the account's.
- Stats `4 Vaccines` and `2 Upcoming` are constants, unrelated to the account's data.
- Notification bell (with unread dot) has no tap handler; there is no notifications feature.
- "Recommended Vets / See all" header action is inert (`_sectionHeader` with no callback);
  the vet card itself — name, rating 4.9, clinic, distance, hours — is invented, and
  **Book Appointment** is `onPressed: () {}`. SRS FR-APT-001 (PROPOSED) requires provider
  data to come from a verified source; presenting an invented vet as bookable violates the
  spirit of that requirement today.
- Three separate `watchPets()` streams are opened in one build (count, today, list) —
  wasteful and can show inconsistent snapshots; consolidate to one stream.

Requirements: FR-HOME-001…003 CURRENT, but FR-HOME-003 ("preview information only when
sourced from available pet records") is violated by the stats/vet card.

### 1.4 My Pets list and search — **Works**

Firestore stream with loading, error+retry, empty, and no-search-results states; count
label; add entry; tap opens detail. Search filters name/breed/notes case-insensitively
(client-side over the streamed collection), clear button, and the query persists per-UID
in SharedPreferences and is restored on entry. Minor: search stream is recreated on every
keystroke (new Firestore listener each time); acceptable at this scale, note for later.
Duplicate pet names crash via Hero tags in the cards (VA-011) — list itself is fine.

Requirements: FR-PET-002, FR-PET-008, FR-PET-009, FR-SEARCH-001…004 CURRENT.

### 1.5 Add / edit pet — **Partial**

Works: bottom-sheet form (name, breed, age, notes) with validation (non-empty name/breed,
integer age 0–30), camera/gallery photo via `image_picker`, on-device compression to
≤ 560 KiB JPEG, edit prefill including existing photo, cancel preserves the record,
returns `Pet` via `Navigator.pop` for the caller to persist, success/failure SnackBars.

Gaps:

- No species, gender, or weight input, although detail screen displays gender/weight
  (VA-021). No vaccination input at all; `isVaccinated` is forced `false` on create and
  unchangeable on edit (VA-022).
- Age range 0–30 (UI) vs 0–100 (rules) unresolved (VA-025).
- Name/breed length limits in rules (80/100) are not mirrored in the form — an over-long
  name passes UI validation then fails at Firestore with a raw error string.
- Error SnackBars interpolate the raw exception (`($error)`) — leaks internal detail,
  against SRS §3.6 error-handling guidance (VA-029).
- The landing screen above the sheet renders its own bottom nav (stack bug, VA-012).

Requirements: FR-PET-001/003/005/006/007, FR-FORM-001…007, FR-IMG-001…005 CURRENT.

### 1.6 Pet detail — **Partial (presentation fabricates medical data)**

Real: photo (Hero), name, breed, age chip, owner notes (with generated fallback sentence),
edit (popup + photo button), delete with confirmation dialog.

Fabricated for **every** pet regardless of record (VA-008, VA-009):

- Gender chip always `Female`; weight chip always `4.2 kg`.
- "Medical History / Up to Date", `2 of 3 vaccines completed`, 67% progress,
  Rabies 23 Jun 2023, FVRCP 12 Jun 2023, Booster due 24 Aug 2026 — identical for a newborn
  unvaccinated pet and any other. This is the single most misleading surface in the app:
  it presents invented clinical history as fact. SRS FR-VAX-001/002 are PROPOSED precisely
  because no vaccination records exist yet.
- Lifestyle chips (Nocturnal/Playful/Calm/Quiet) are constant.
- Pet-switcher pill in the top bar looks tappable (chevron) but has no handler; its
  unbounded name text is an overflow source (VA-019).
- After a successful edit the screen pops back to the list instead of showing the updated
  pet (because it is stateless over a stale `Pet` snapshot) — acceptable but jarring;
  repair should refresh in place or document the behaviour.

Requirements: FR-NAV-004, FR-PET-003/004 CURRENT; FR-VAX-001/002 PROPOSED.

### 1.7 Health Check — **Mock**

`CheckScreen` is a stateless visual: four hardcoded sample pets (Luna selected), the
question "Is Luna experiencing any of these?", five symptom rows with "Respiratory
problems" pre-selected, duration chips with "1–3 days" pre-selected, an inert photo-upload
row, inert back/Close, a fake "Step 1 of 3 / 33%" progress bar, and a Continue button with
`onPressed: () {}`. Nothing is selectable, nothing is collected, nothing happens
(VA-001, VA-002). It does not read the signed-in user's pets at all — a user with no pets
still sees Luna.

Repair requirement (bounded, non-clinical): make it a real guided intake over the user's
own pets — select pet → select symptoms → duration → optional photo → summary/prepare-for-
vet-visit outcome with urgent-care escalation copy — **without** diagnosis, triage scoring,
or treatment advice until a veterinary-reviewed rule set exists (SRS FR-CHECK-002…005,
P0 safety gate). Empty state when the user has no pets (route to Add Pet).

Requirements: FR-CHECK-001 PARTIAL; FR-CHECK-002…005 PROPOSED.

### 1.8 Learn (pet care awareness) — **Mock/Partial**

Static hero, five category chips (All pre-selected), one featured article, four article
rows with read times and a "2.1k views" figure. No chip or article has a tap handler; there
is no article content anywhere in the repo (VA-007). Repair options, in order of honesty:
(a) implement category filtering over a local content catalogue + article detail pages with
real copy; or (b) reduce to a clearly-labelled static tips page. Shipping tappable-looking
rows that do nothing is not an option. SRS FR-LEARN-002/003 (approved content, author/
reviewer metadata) are PROPOSED for a future CMS; local bundled content must still not
invent view counts.

Requirements: FR-LEARN-001 PARTIAL; FR-LEARN-002/003 PROPOSED.

### 1.9 Profile and settings — **Partial**

Real: display name + email from Firebase Auth, working Log Out button.
Dead: Personal Information, My Pets, Notifications, Help & Support tiles (chevrons, no
handlers — VA-007); avatar is a bundled asset; "PET PARENT" badge is constant. My Pets
tile should at minimum switch tabs; the others need real destinations (edit display name,
notification preferences, help/about) or removal. Logout gaps: VA-014.

Requirements: FR-PROFILE-001/002 CURRENT.

### 1.10 Data, security, platform — **Works with known gaps**

- Per-UID Firestore isolation enforced in rules and repository (DATA-001, SEC-001…004).
- Photo pipeline respects Firestore document limits (FR-IMG-002…005).
- Search preference UID-scoped, no secrets in SharedPreferences (SEC-005/007).
- Gaps: age-range mismatch (VA-025); rules accept unvalidated extra fields; broad
  `users/{uid}` document grant; no hosting config (VA-028); CI doesn't trigger on the
  repair branch (VA-026); app label `vet_aware_ai` on Android/iOS/web (VA-024);
  `cupertino_icons` unused and repo-hygiene files tracked (VA-023); overflow on
  welcome/login/detail at small sizes / large text (VA-017…VA-019); duplicate-name Hero
  crash (VA-011).

## 2. Requirements the repair must satisfy (acceptance-level)

Derived from SRS CURRENT/PARTIAL items plus the defect register. IDs `AC-*` are defined in
`04-implementation-plan-and-traceability.md` §4 and traced there.

1. **No dead controls.** Every tappable-looking element performs its labelled action, is
   visibly disabled with a reason, or is removed. (VA-001…VA-007)
2. **No fabricated data.** Nothing presented as the user's, their pet's, or a provider's
   fact may be a constant: identity, stats, gender, weight, vaccines, lifestyle, vet,
   view counts. Unknown ⇒ honest empty/unknown state. (VA-004, VA-005, VA-008, VA-009)
3. **Model completeness.** Pet carries species, gender, weight, and vaccination records;
   form, detail, rules, and migration of existing documents agree. (VA-021, VA-022)
4. **Navigation integrity.** One shell instance; login/logout leave a clean stack; deep
   link/refresh never crashes. (VA-012…VA-016)
5. **Layout robustness.** No overflow at 320 px width, small heights, or 1.3× text scale
   on welcome, login, detail. (VA-017…VA-019)
6. **Clinical safety.** Check flow collects and summarises; it never diagnoses, scores
   urgency from unreviewed rules, or recommends treatment. Red-flag copy directs to a vet.
7. **Security/config hygiene.** Rules validate every persisted field; options file never
   committed; hosting + rules deployable by the owner with his own Gmail
   (`05-security-and-firebase-setup.md`).

## 3. Explicitly out of scope for the repair

SRS PROPOSED areas stay proposed unless the owner promotes them: medication records
(FR-MED-*), reminders/notifications delivery (FR-REM-*), provider directory & booking
(FR-APT-*), medical-history timeline (FR-HIST-*), vet sharing/roles (FR-SHARE-*), content
CMS (FR-CMS-*), email verification policy (FR-AUTH-007). The repair must not fake any of
these with static UI — that is how the current defects arose. Password reset
(FR-AUTH-006) is the one PROPOSED item recommended for promotion, as it is small and
prevents permanent lockout.
