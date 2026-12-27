![VetAware Dashboard](docs/dashboard.svg)

# VetAware AI

Pet profiles, vaccination records and guided care checks for pet owners.
Built with Flutter; accounts and pet data are backed by Firebase
(Authentication + Cloud Firestore).

## What the app does

- **Accounts** — email/password sign-up, sign-in, password reset and
  sign-out via Firebase Auth. Your name/email shown in the app come from
  your account.
- **My Pets** — create, edit, search, favourite and delete pet profiles
  (species, breed, age, date of birth, gender, weight, photo, notes).
  Pets are stored in Firestore at `users/{your-uid}/pets` and are only
  accessible to your signed-in account (enforced by `firestore.rules`).
  Photos are compressed and stored with the pet record.
- **Vaccination records** — status is shown honestly as *Vaccinated*,
  *Not vaccinated* or *Unknown*, with vaccine name, date, next due date
  and clinic when recorded. Older records using the legacy `isVaccinated`
  flag are migrated automatically.
- **Health Check** — a 3-step guided check (choose pet → symptoms,
  emergency signs, duration, severity → guidance). Emergency red flags
  (e.g. difficulty breathing, collapse, seizure, suspected poisoning)
  escalate immediately to "seek veterinary care now".
- **Learn** — bundled, searchable pet-care articles with category filters.
  Each article shows its source/review note.
- **Appearance** — white/cream design with a selectable accent theme
  (Deep Red, Lavender, Emerald, Warm Orange) in Profile, saved per user
  on the device.

## Health-check disclaimer

VetAware AI does **not** diagnose illness, does not recommend medication
or dosages, and does not replace a veterinarian. Health-check output is
general guidance only. If you are worried about your pet, contact a
veterinarian; for emergency signs, seek veterinary care immediately.

## Setup

Prerequisites: Flutter SDK, and a Firebase project with Email/Password
auth and Cloud Firestore enabled.

```bash
flutter pub get
# Generate your own Firebase config (not committed):
dart pub global activate flutterfire_cli
flutterfire configure
flutter run            # or: flutter run -d chrome
```

`lib/firebase_options.dart` and `android/app/google-services.json` are
gitignored and generated per developer. CI uses the compile-only stub in
`tool/ci/firebase_options.dart`, so passing CI does not prove live
Firebase configuration or deployed rules.

Deploy rules/hosting with the Firebase CLI:

```bash
firebase deploy --only firestore:rules
flutter build web && firebase deploy --only hosting
```

## Verify

```bash
flutter analyze
flutter test
flutter build web
```

## Notes

- Validation limits in the UI mirror `firestore.rules` (e.g. age 0–30).
- Theme/search preferences are stored locally with `shared_preferences`,
  keyed per user; no passwords or tokens are stored locally.
