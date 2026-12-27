# VetAware AI — Security and Firebase Setup

| Field | Value |
|---|---|
| Document | `docs/engineering/05-security-and-firebase-setup.md` |
| Firebase project | `vetaware-ai-a4` — Android + Web, Firestore `(default)` in `asia-south1`, Email/Password auth, **no Firebase Storage** |
| Audience | The project owner (Haseeb), signing in with **his own Gmail** that owns/has access to `vetaware-ai-a4` |
| Companion | `docs/ASSIGNMENT_4_SETUP.md` (original A4 note; this document supersedes it for the repair) |

> **Golden rule:** `lib/firebase_options.dart` and `android/app/google-services.json` are
> generated on your machine, are listed in `.gitignore`, and must **never be committed** —
> not to the repair branch, not "just temporarily". If one ever lands in Git history, treat
> it as exposed: remove it, and rotate/restrict the API key in Google Cloud Console.

---

## 1. Security model in one page

- **Identity:** Firebase Authentication (Email/Password). The app never stores passwords;
  `shared_preferences` holds only a UID-scoped last-search string
  (`vetaware_last_pet_search_{uid}`).
- **Authorisation:** Firestore rules are the security boundary — not the UI. A signed-in
  user can read/write only `users/{theirUid}/pets/{petId}`; create/update validate field
  types/lengths and pin `ownerUid`; updates cannot transfer ownership. Everything else is
  denied by default (no catch-all allow).
- **Client config is not a secret, but still isn't committed.** Firebase web/Android API
  keys identify the project; they don't grant access by themselves — rules + Auth do.
  The repo keeps generated config out of Git by policy so each machine generates its own
  and keys can be restricted per app. **Never** put a service-account key, private key, or
  Admin SDK credential in the app, the repo, or CI.
- **CI placeholder:** `tool/ci/firebase_options.dart` contains fake values
  (`000000000000…`) so GitHub Actions can compile/analyze/test/build without real config.
  It must never be used to run the app, and real generated config must never replace it.
- **Photos:** compressed on-device to ≤ 560 KiB JPEG, stored Base64 in the pet document.
  No Storage bucket, no public URLs. Document-size limits are enforced in
  `PetImageService` and mirrored in rules (`imageBase64` ≤ 770 000 chars).
- **Known gaps being repaired:** age limit mismatch UI vs rules (VA-025); rules currently
  accept extra unvalidated fields, so new model fields (species/gender/weight/
  vaccinations) must be added to `validPet()` in the same change that ships them;
  raw exception text shown in SnackBars (VA-029); logout not clearing local search state
  (VA-014). See `03-bug-register.md`.

## 2. Prerequisites (owner machine)

1. Flutter SDK (CI pins 3.47.5 stable) — `flutter --version`.
2. Firebase CLI — `firebase --version` (install: `npm install -g firebase-tools` or the
   standalone binary from firebase.google.com/docs/cli).
3. FlutterFire CLI — `dart pub global activate flutterfire_cli`, and ensure the Pub cache
   bin directory is on `PATH` (Windows PowerShell:
   `$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"`).
4. The Gmail account that owns `vetaware-ai-a4` (or has Editor/Owner access in the
   Firebase console). No other account can configure or deploy this project.

## 3. Sign in and configure (first time on a machine)

Run from the repository root (`vet_aware_ai/`):

```bash
# 1. Sign in to Firebase with YOUR Gmail (browser opens; pick the account
#    that owns vetaware-ai-a4).
firebase login

# 2. Confirm you can see the project.
firebase projects:list        # vetaware-ai-a4 must be listed

# 3. Generate local client configuration for Android + Web.
flutterfire configure --project=vetaware-ai-a4 --platforms=android,web
```

What step 3 does:
- Writes `lib/firebase_options.dart` (used by `lib/main.dart`) and
  `android/app/google-services.json` — **both gitignored, never commit them.**
- Registers/uses the Android app (`com.example.vet_aware_ai`) and Web app already recorded
  in `firebase.json`; do not change the Android application ID, or the generated config
  will no longer match the registered app.
- If it asks to overwrite `firebase.json` platform metadata, accept only if the project ID
  stays `vetaware-ai-a4`; review the diff before committing `firebase.json` itself
  (that file *is* committed and contains no secrets).

Then verify locally:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome     # or an Android device/emulator
```

Sign up with a throwaway email, add a pet, restart the app — the pet must still be there
(Firestore persistence), and a second account must not see it.

**If `firebase login` picks the wrong Google account:**
`firebase logout`, then `firebase login` again and choose the correct Gmail. Check with
`firebase login:list`. Never share your Google password or 2FA codes with anyone to "let
them deploy" — add them as a project member in the Firebase console instead, or run the
deploy commands yourself from §6.

## 4. Firebase console settings to confirm (one time)

In console.firebase.google.com → project `vetaware-ai-a4`, signed in as owner:

1. **Authentication → Sign-in method:** Email/Password **enabled**. (Social providers are
   not used; the app's social buttons are being removed — VA-006.)
2. **Firestore Database:** `(default)` database exists, region `asia-south1`. If it shows
   "test mode" rules, deploying §6 replaces them — do not submit/demo on test-mode rules.
3. **Project settings → Your apps:** Android app `com.example.vet_aware_ai` and the Web app
   exist (FlutterFire uses these).
4. **Authentication → Settings → Authorized domains:** includes your Hosting domain
   (`vetaware-ai-a4.web.app` / `vetaware-ai-a4.firebaseapp.com`) and `localhost` for
   development, so sign-in works on the hosted build.
5. Optional hardening: restrict the web/Android API keys in Google Cloud Console
   (APIs & Services → Credentials) to the Firebase APIs the app uses.

## 5. Firestore rules — what ships and what changes in the repair

Current `firestore.rules` (committed, deployable):

- `users/{userId}/pets/{petId}`: owner-only read/delete; create/update owner-only +
  `validPet()` (ownerUid pinned, name 1–80, breed ≤ 100, age int 0–100,
  `isVaccinated` bool, notes ≤ 2000, `imageBase64` null or ≤ 770 000 chars).
- `users/{userId}` document: owner read/write (app doesn't use it yet).

Repair changes to rules (same PR as the model change, VA-021):
- Validate new fields when present: `species`/`gender` from allowed string sets,
  `weightKg` number in a sane range, `vaccinations` list of maps with string
  type/date and length caps; keep them **optional** so existing documents and older app
  builds keep working.
- Align the age ceiling with the form decision (recommended 0–100 both sides, VA-025).
- Consider dropping the bare `users/{userId}` write grant if still unused.
- Add rules emulator tests: unauthenticated denied; other user's pets denied; owner CRUD
  allowed; malformed new fields denied; `ownerUid` transfer denied (SEC-001…004).

## 6. Deploy — rules and hosting (owner, his Gmail)

Prerequisite in code: `firebase.json` must gain a `hosting` block (VA-028) —
`public: "build/web"`, SPA rewrite `** → /index.html` (so deep links/refresh work with
the ID-addressed pet route, VA-016). Until that lands, only the rules deploy below works.

```bash
# From repo root, signed in as the owner Gmail (firebase login:list to check).

# 1. Deploy Firestore rules only (safe, do this whenever rules change).
firebase deploy --only firestore:rules --project vetaware-ai-a4

# 2. Build the web app with YOUR generated config (lib/firebase_options.dart
#    must be the real FlutterFire output, not the CI placeholder).
flutter build web --release

# 3. Deploy hosting.
firebase deploy --only hosting --project vetaware-ai-a4

# Or both together once hosting is configured:
firebase deploy --only firestore:rules,hosting --project vetaware-ai-a4
```

After deploying:
1. Open the Hosting URL printed by the CLI (`https://vetaware-ai-a4.web.app`).
2. Sign up/in, add a pet with photo, refresh the page on a pet detail URL — it must
   reload the pet, not crash or 404.
3. Confirm in Firebase console → Firestore that data sits under
   `users/{yourUid}/pets/…`, and Authentication shows your user.
4. `git status` must show **no** `lib/firebase_options.dart` or
   `android/app/google-services.json` as untracked-to-add; if it does, stop — the
   `.gitignore` entries were lost; restore them before committing anything.

## 7. Day-to-day rules for everyone touching this repo

- Never commit: `lib/firebase_options.dart`, `android/app/google-services.json`,
  `google-services.json` anywhere, service-account JSON, `.env` with secrets, keystores
  (`*.jks`/`*.keystore`) or their passwords.
- Never paste real Firebase config values into issues, docs, or chat; refer to the
  project ID (`vetaware-ai-a4`) only.
- CI uses only the placeholder in `tool/ci/`; do not add real config to GitHub secrets
  for this app — analyze/test/build don't need it.
- Test accounts: use throwaway emails; delete test users/pets from the console when done.
  Never test with another person's real account or pet data.
- If a secret is ever committed: remove it from the tree, rotate/restrict the key in
  Google Cloud Console, and assume the old value is public forever (history rewriting
  alone is not a fix).
- Rules changes are code changes: PR + emulator tests + owner deploy (§6). Editing rules
  only in the console makes the repo lie about production — don't.
