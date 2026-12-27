# Phase 5b integration — defect register

Date: 2026-12-23. Branch: `repair/complete-fix`. Zero paid actions taken.

## Fixed in this integration

| # | Defect | Fix | Evidence |
|---|--------|-----|----------|
| 1 | `/statistics` missing from `RoleRouting.protectedRoutes`, so a signed-out / not-explicitly-entered visitor was not redirected to welcome by the routing guard (screen itself still required sign-in in `main.dart`) | Added `'/statistics'` to `protectedRoutes` in `lib/services/role_routing.dart` | `flutter analyze` clean; full suite 241/241 |
| 2 | `BColors` in `lib/services/local_store.dart` still ivory/burgundy while the rest of the app moved to the pastel reference; `StatusBadge` was burgundy/white | BColors remapped to pastel family (#F4F3F0 ground, lavender/mint/yellow/blue, charcoal #202124 primary action; legacy names kept), badge now pastel-lavender/charcoal | Golden screenshots regenerated; spot-checked home/login/clinical |
| 3 | Doctors had no Statistics entry point (owner: Health menu + Profile) | "Statistics" row in doctor home "How can I help?" (`lib/screens/doctor_dashboard_screen.dart`) → `/statistics` (screen already supports doctor role) | `statistics_doctor_populated.png` |
| 4 | Logout logic duplicated in Profile and Admin with divergent copy | Both now delegate to shared `confirmAndLogout` (`lib/widgets/logout_button.dart`): confirm → sign out → clear session state → reset to `/landing` | Existing logout flow test passes |
| 5 | Admin overview count cards overflowed at 390px width (found by new populated screenshot test) | Grid `childAspectRatio` 1.45 → 1.18; count text given explicit charcoal colour | `admin_overview_populated.png`, no overflow exception |
| 6 | Bottom-nav labels lost the theme font (`AnimatedDefaultTextStyle` replaces ambient style) — rendered in fallback/test font | Nav label style now carries `textTheme.bodyMedium.fontFamily` | `owner_home_populated.png` labels in Manrope |

## Screenshots (synthetic populated data, golden tests)

`test/phase5b_screenshots_test.dart` → `docs/ui-review/phase5b/`:
`owner_home_populated.png`, `doctor_home_populated.png`,
`admin_overview_populated.png`, `statistics_owner_populated.png`,
`statistics_doctor_populated.png`. Data is injected fixture data via
test seams only — not a live account. Compared visually against the
pastel reference (italic welcome, black pill actions, mint overview
card, segmented control, pastel category rows, floating pill nav):
composition matches; statistics screen matches the reference
Statistic layout (Day/Week/Month/Year pill, hatched bar chart with
mint active bar, category bars).

Note: live authenticated screenshots were not taken — the test-account
password is not recorded in `~/memory/topics/vetaware-ai.md` (it states
the password was given only in chat), so the synthetic-fixture route
was used instead of guessing/recovering credentials.

## Verification

- `flutter analyze`: No issues found.
- `flutter test`: 241/241 passed (206 non-golden + 35 golden;
  29 goldens intentionally updated for the pastel redesign).
- `flutter build web --release`: built; `main.dart.js` sha256
  `e15b88769849afb7378711951793affe8165a6cad3571e22a91f6f9d5230bd9a`.
- Firebase Hosting deploy (hosting only, project `vetaware-ai-a4`):
  release complete. Live `https://vetaware-ai-a4.web.app/` → 200;
  live `main.dart.js` → 200, byte-identical sha256 to the local build.

## Still open / blocked (not fixed here)

1. Binary files (golden/screenshot PNGs, assets) cannot be pushed via
   the GitHub connector text snapshot — pending owner's binary push /
   Contents access. This includes the phase5b PNGs.
2. CI: GitHub App Workflows permission still required from owner.
3. Firebase Storage + Cloud Functions require Blaze (paid) — skipped
   under zero-paid rule; pet/user images remain compressed base64 in
   Firestore.
4. No AI provider key: guided triage only, not real AI.
5. Catalog seeding (50 adoption + 50 store) needs an admin-role
   account action by the owner.
6. Payments remain sandbox; no APK/AAB (no Android SDK); real-device
   push unverified.
7. Live authenticated (real test-account) dashboard screenshots still
   unverified — see note above.
