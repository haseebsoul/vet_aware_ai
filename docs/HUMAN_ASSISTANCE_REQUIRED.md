# HUMAN ASSISTANCE REQUIRED — VetAware AI

**Standing rule: ZERO paid actions.** No Blaze upgrade, billing account,
trial, purchase, or paid API key is to be enabled for any item below.
Items that cannot be done without payment are listed under
"Paid — impossible under zero-paid rule" and stay undone; the app's
honest fallbacks (bundled catalog, guided triage, cash on delivery)
remain the presented behaviour.

- Repo: `haseebsoul/vet_aware_ai`, branch `repair/complete-fix` only
  (never `main`, never force-push).
- Firebase project: `vetaware-ai-a4` (`.firebaserc`), live app
  https://vetaware-ai-a4.web.app
- Evidence checked: 2026-12-23, local HEAD
  `8e2439d4d1a9ec8a5700358f20aca9063cd5cc03`, remote
  `origin/repair/complete-fix` =
  `586610c9415de40d2e5d704d4b1bede0e918c0fd` (after `git fetch`).

## Evidence

### 1. Catalog seed (Firestore `products` / `adoptionListings`)

- Unauthenticated REST count attempt, 2026-12-23:
  `GET https://firestore.googleapis.com/v1/projects/vetaware-ai-a4/databases/(default)/documents/products?pageSize=5`
  and the same for `adoptionListings` both returned
  **HTTP 403 `PERMISSION_DENIED` "Missing or insufficient permissions."**
  So the live document count is **UNVERIFIED from outside** — 403 is
  not evidence of 0 documents.
- Why: `firestore.rules` lines 344–362 — both collections are
  `allow read: if signedIn();` and `allow create, update, delete:
  if isAdmin();`. `isAdmin()` (lines 19–29) requires the custom claim
  `admin: true` **or** legacy `users/{uid}.role == 'admin'`. Role
  self-escalation is blocked by the same rules, so no signed-in
  non-admin (and no agent session) can seed or even count.
- What would be seeded: `tool/seed_catalog.json` contains exactly
  **50 `adoptionListings` + 50 `products`** (verified by parsing the
  JSON), generated from the bundled catalog in
  `lib/data/demo_catalog.dart`. In-app path exists:
  `lib/screens/admin_screen.dart` → "Seed catalog to Firestore" →
  `CatalogRepository.seedCatalogToFirestore()`
  (`lib/services/catalog_repository.dart:66`), idempotent by document
  id. Script path: `tool/seed_catalog.js` needs
  `GOOGLE_APPLICATION_CREDENTIALS` (service account) — none exists in
  the workspace and none should be pasted into chat. The Firebase CLI
  has no Firestore document import/write command, and it is not
  installed in this workspace (`firebase: command not found`).
- Current behaviour until seeded: Discover/Store read Firestore first
  and fall back to the bundled 50+50 catalog, labelled "Catalog"
  without live-availability claims (`docs/CATALOG_SEEDING.md`).

### 2. Binary assets missing on the remote branch

- Local tree: **137 files under `assets/`** (136 binary + `CREDITS.md`,
  ~11 MB): `assets/images/` 15 (13 JPG + `app_icon.png` + credits),
  `assets/images/pets/` 50 JPG, `assets/images/products/` 50 JPG,
  `assets/sounds/` 17 WAV, `assets/fonts/` 5 Manrope TTF.
  `pubspec.yaml` declares `assets/images/`, `assets/images/pets/`,
  `assets/images/products/`, `assets/sounds/` plus the 5 font files —
  every declared path exists locally; nothing declared is missing.
- Remote `586610c` tree: only **15 files under `assets/`** (14 binary,
  all in `assets/images/`; no `pets/`, `products/`, `sounds/`, or
  `fonts/`). Repo-wide binaries: **258 local** (122 PNG, 113 JPG,
  17 WAV, 5 TTF, 1 ICO) vs **51 remote** (41 PNG, 9 JPG, 1 ICO).
  **215 local binary paths do not exist on the remote at all**;
  `git diff FETCH_HEAD HEAD` = 260 files (215 added, 33 modified,
  12 deleted), of which 255 are binary paths (215 A / 32 M / 8 D).
  Remote `pubspec.yaml` already declares the missing asset dirs/fonts,
  so a fresh clone of the remote branch cannot build as-is.
- Why the agent cannot push them: the GitHub connector's snapshot
  push is **UTF-8 text only** — connector reference
  `/opt/hatch/connectors/github/references/snapshot-push.md`:
  "a snapshot commit creating or updating UTF-8 files, without
  deletions, local Git history, tags, branches, file modes, symlinks,
  or binary contents" (≤2,000 files, ≤16 MiB UTF-8; non-UTF-8 content
  rejects the whole snapshot). That is why remote commits are
  text snapshots ("binaries pending credentialed push" in their
  messages). Histories have diverged: local is 16 commits ahead,
  remote has 8 text-snapshot commits not in local — a plain
  `git push` will be rejected as non-fast-forward and must be
  reconciled by merge, **not** force-push.

### 3. CI workflow (`.github/workflows/flutter-ci.yml`)

- Local file: name `Flutter CI`; triggers `push` to
  `main, assignment-3-work, assignment-4-work, 001-a3-interactive-flow,
  repair/complete-fix`, `pull_request` to
  `main, assignment-3-work, assignment-4-work, repair/complete-fix`,
  plus `workflow_dispatch`. Job `analyze-test-build` on
  `ubuntu-latest` + `windows-latest`: checkout, compile-only
  `tool/ci/firebase_options.dart` copy, Flutter 3.47.5 stable,
  `flutter pub get`, `flutter analyze`, `flutter test`,
  `flutter build web --release`.
- Remote file at `586610c` is identical **except it lacks
  `repair/complete-fix`** in both `push` and `pull_request` branch
  filters (the only diff). So pushes to the repair branch do not
  trigger CI at all, and a manual `workflow_dispatch` run would build
  the remote tree that is missing the declared binary assets.
- Why the agent cannot fix it via the connector: writing under
  `.github/workflows/` requires the GitHub App **Workflows**
  permission, which the owner reports is absent / not offered in the
  Muse GitHub App installation settings. The connector therefore
  cannot create/update the workflow file; only a credentialed
  `git push` by the owner (normal GitHub auth carries workflow
  scope) or a GitHub web-UI edit can land it.

## Tasks by group

### GitHub

| Task | Reason | Where | Required action | Permission | Cost | Verification |
|---|---|---|---|---|---|---|
| Land updated `flutter-ci.yml` (adds `repair/complete-fix` to push + PR filters) | Remote workflow omits the repair branch, so CI never runs on it; connector lacks Workflows permission (owner-reported absent in App settings) | GitHub repo `haseebsoul/vet_aware_ai`, branch `repair/complete-fix`, `.github/workflows/flutter-ci.yml` | Push the local file with normal GitHub auth (same push as binaries below), or edit the two branch lists in the GitHub web UI | Repo write + `workflow` scope (owner's own account) | Free (public-repo Actions) | File on GitHub shows `repair/complete-fix` in both filters; a push to the branch starts a `Flutter CI` run in the Actions tab |
| Confirm CI green on ubuntu + windows | CI has never run on the repair branch with real assets | GitHub → Actions → Flutter CI | After the push, watch the run; fix only real failures (do not weaken tests) | Repo read | Free | Both matrix jobs pass `flutter analyze`, `flutter test`, `flutter build web --release`; share the run link |

### Laptop (owner's machine, credentialed git)

| Task | Reason | Where | Required action | Permission | Cost | Verification |
|---|---|---|---|---|---|---|
| Push the 215 missing binaries + reconcile diverged history | Connector snapshot push is UTF-8-only (see Evidence 2); local 16 commits vs remote 8 text-snapshot commits | Owner laptop with this local tree (or delivered zip) cloned/extracted | `git fetch origin`; merge `origin/repair/complete-fix` into local `repair/complete-fix` (resolve text duplicates keeping local content; never force-push, never touch `main`); then `git push origin repair/complete-fix` | Owner GitHub credentials on own machine (never share password/token in chat) | Free | `git ls-tree -r --name-only origin/repair/complete-fix \| grep -c '^assets/'` = 137; remote binary count 258; fresh clone builds |
| Re-verify fresh clone | Remote `pubspec.yaml` declares assets that were missing remotely | Clean folder on laptop | Clone branch, `flutter pub get && flutter analyze && flutter test && flutter build web --release` | None beyond clone | Free | All pass from clone alone (compile-only `lib/firebase_options.dart` from `tool/ci/` if real config absent) |

### Firebase (console / in-app, free Spark plan only)

| Task | Reason | Where | Required action | Permission | Cost | Verification |
|---|---|---|---|---|---|---|
| Make one account admin | Catalog write + doctor verification are admin-only; rules block self-escalation; unauthenticated count returns 403 | Firebase console → Firestore → `users/{uid}` of owner's account | Set `role` = `admin` on that one user doc (console edit bypasses rules as project owner) | Firebase project owner/editor on `vetaware-ai-a4` | Free (Spark) | Sign in to live app; Admin screen opens instead of locked screen |
| Seed catalog 50 + 50 | `products`/`adoptionListings` count unverifiable externally (403); app currently falls back to bundled catalog | Live app https://vetaware-ai-a4.web.app → Admin → Overview | Press "Seed catalog to Firestore" once (idempotent by id; safe to re-run). Alternative: `tool/seed_catalog.js` with own service-account file kept on laptop only | Admin role from previous row (or service account) | Free (100 doc writes, Spark quota) | Console shows `products` = 50 docs and `adoptionListings` = 50 docs with `catalogSeed: true`; Discover/Store load from Firestore; report both counts |
| Verify demo doctor | Booking rules require `doctors/{uid}.verified == true`, admin-set by design | Firebase console → Firestore → `doctors/{doctorUid}` | Set `verified` = `true` for the demo doctor account | Project owner/editor | Free | Doctors screen lists the doctor as bookable; owner account can book; doctor sees the appointment |
| Report live counts back | Agent cannot read signed-in-only collections | Chat | Send the two collection counts (and CI run link) after seeding | None | Free | Counts recorded against this doc; catalog blocker closed only then |

### Paid — impossible under zero-paid rule (do NOT do)

| Task | Reason | Where | Required action | Permission | Cost | Verification |
|---|---|---|---|---|---|---|
| Deploy Cloud Functions (`aiChat`, `verifyDoctor`, `updateUserRole`, `deleteUserAccount`) | 2nd-gen functions + Secret Manager require Blaze billing | Firebase project `vetaware-ai-a4` | **None — prohibited.** Code stays in `functions/` undeployed; app uses labelled guided-triage fallback | Would need billing account | Paid (Blaze) | N/A — verify instead that AI chat honestly shows guided-triage labelling |
| Set `GEMINI_API_KEY` secret / live AI | Secret Manager + provider key require Blaze and a paid/quota API key | Firebase console / Google AI | **None — prohibited.** Never put a provider key in the client or chat | Would need billing + API key | Paid | N/A — no key in repo/client (grep clean) |
| Firebase Storage uploads (pet/report photos to cloud) | Storage bucket provisioning requires Blaze on new projects | Firebase console → Storage | **None — prohibited.** Photos stay local/per-device as currently implemented; `storage.rules` stays undeployed | Would need billing account | Paid (Blaze) | N/A — state the limit honestly in demo |
| Online payments / merchant checkout | No merchant account; gateway fees | Payment provider | **None.** Cash on delivery only, as presented in app | Merchant account | Paid/fees | N/A — checkout shows COD only |

## Closing rule

A blocker above is closed only with the verification evidence in its
row (counts, run link, clone build) — not by intention or screenshot
alone. Until then: catalog = bundled fallback, CI = not run on
`repair/complete-fix`, remote branch = missing 215 binary paths,
live AI/Storage/Functions = unavailable by zero-paid rule.

## Phase 6 update (2026-12-23)

- Official icon: `assets/icon/vetaware_icon.svg` (1024 master) +
  `vetaware_icon_1024.png`; sage `#C8DFDC`, burgundy `#713C4D`
  paw-heart, ivory cross. Android mipmaps, iOS AppIcon set, web
  favicon + PWA icons regenerated and size-verified locally. These
  PNGs are binary, so they join the laptop-push list above; the SVG
  master is text and pushed via connector.
- CI run 175 analyze failure (missing declared asset directories on
  the remote checkout): fixed in-repo with `.gitkeep` in every
  declared asset directory plus `tool/ci/ensure_asset_dirs.py`
  (recreates dirs, compile-only placeholder fonts when real Manrope
  binaries are absent — no-op once binaries land) wired into
  `flutter-ci.yml` before `flutter pub get`, Flutter pinned 3.50.3.
  Verified locally in a binary-stripped copy: analyze clean.
  Full CI test/build green still requires the real binary assets
  (golden/image tests) — that remains the laptop push above; no
  test was weakened or skipped.


---

## Work branch update (2026-12-23 — supersedes older branch/CI notes above)

### Repository state

- Work is being done on `work/vetaware-completion`, based on
  `repair/complete-fix`. A **draft PR targets only
  `repair/complete-fix`**. It has not been merged.
- `main` has not been modified. No force-push, Firebase billing change,
  live Firebase deployment, or live-data migration has been performed.
- The current GitHub Actions workflow now includes both
  `repair/complete-fix` and `work/vetaware-completion` in its branch
  filters. It exports the active Flutter SDK path and runs auxiliary
  script checks plus the Cloudflare Worker unit tests.

### Work completed in the work branch

- Added clinic/shelter/vendor role assignment and role-owned Firestore
  workspace CRUD, with rules binding records to the signed-in owner and
  assigned role.
- Added an Admin SDK script to synchronize admin custom claims without
  committing service-account credentials.
- Admin UI prefers secure callable role/doctor-verification functions
  when available; Spark fallback is explicit. Admin self-demotion is
  blocked when the callable is unavailable.
- Firestore doctor verification is now authoritative in
  `doctors/{uid}.verified`, which is admin-only writable and revocable
  without a deployed callable.
- Client SDKs can create notifications only in their own inbox.
  Cross-user inbox writes are trusted-backend-only.
- Sandbox orders cannot be edited by client SDKs after placement.
- CI can generate temporary fallback fonts and deterministic WAV test
  fixtures when binary assets are absent. These are **not production
  assets** and must never be treated as a release-ready replacement.
- Added an optional Cloudflare Workers AI backend using Firebase ID-token
  validation, per-request consent, profile opt-out checks, request limits,
  and a free-tier model. Flutter uses it only when
  `VETAWARE_AI_WORKER_URL` is supplied at build time; otherwise it keeps
  the existing Firebase callable path.

### Remaining human actions — free only

| Task | Required action | Cost | Verification |
|---|---|---|---|
| Deploy the optional AI Worker | On a Cloudflare account kept on the **Free** plan: create the `AI_RATE_LIMITS` KV namespace, place its ID in `workers/ai-proxy/wrangler.toml`, set `FIREBASE_WEB_API_KEY` with Wrangler, deploy, then rebuild Flutter with `--dart-define=VETAWARE_AI_WORKER_URL=https://YOUR-WORKER.workers.dev` | $0 within free quotas; AI stops when quota is exhausted. KV is limited to 1,000 writes/day, so the Worker fails closed after its global free write allocation | `/health` returns `ok`; an opted-in signed-in account gets a model reply; no provider key is present in Flutter |
| Restore the real binary assets | Use the owner's local tree to push the real licensed Manrope fonts, pet/product images and WAV files through normal authenticated Git; do not replace them with CI fixtures | Free | Fresh clone contains the real asset files; screenshots use real fonts; no CI placeholder-generation messages |
| Verify the draft PR | Wait for both Ubuntu and Windows jobs; address genuine failures without removing tests | Free | Both matrix jobs pass analyze, tests and web build |
| Verify live role workflows | Use separate owner, doctor, clinic, shelter and vendor accounts; test isolation and persistence on the deployed app after an authorized deployment | Free | Evidence records for each role; unauthorized cross-account reads/writes denied |

### Explicitly blocked by the zero-paid rule

- **Firebase Storage:** Firebase's current policy requires Blaze to access Cloud Storage for Firebase, including existing buckets, from February 3, 2026 onward. Do not upgrade the project or attach a billing account. Firebase Storage integration and migration therefore remain blocked. Keep Base64/local fallbacks labelled honestly; a different free storage provider would require a separate architecture decision.
- **Firebase Cloud Functions deployment:** remains undeployed under the no-Blaze rule. The optional Cloudflare Worker is the free AI alternative; other server-side triggers still need a free-compatible backend or remain unavailable.
- **Online payment processing:** remains unavailable without an authorized merchant/payment provider.

### Verification status

The work branch is still under CI review. The CI-generated fonts and WAVs only make the remote snapshot testable; they do not repair the missing production binaries. No live Firebase rules, Storage rules, Functions or production data have been deployed or changed by this work.
