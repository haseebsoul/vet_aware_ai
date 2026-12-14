# VetAware AI

VetAware AI is an existing Flutter and Firebase pet-care application. The `feature/vetaware-platform-completion` branch extends the Assignment 4 foundation with owner profiles, persistent pet health notes and reminders, a rules-based guided health check, veterinary education references, verified-vet discovery, provider applications, clinic availability and transactional appointment requests.

## Current features

- Firebase email/password sign-up, sign-in, restored sessions, sign-out and password reset.
- Firestore profiles and owner-scoped pet records with compressed Base64 photos at `users/{uid}/pets/{petId}`.
- Pet search, edit, delete protection when dependent history exists, and persisted favorites.
- Pet health history and due-date reminders, plus owner-managed reminders.
- A non-diagnostic, conservative guided health check saved to pet history.
- A local educational library with source links to AVMA, AAHA and CDC references.
- A Firestore directory showing only verified, active provider profiles.
- A veterinarian application and administrator-controlled approval contract.
- 30-minute appointment slots and owner request/provider response workflows using Firestore transactions.
- In-app reminder center. No push delivery while the app is closed is claimed.

No real provider is seeded in source. A directory with no administrator-approved profile displays an honest empty state.

## Prerequisites and run

Flutter 3.47.5 / Dart 3.13.4 is the verified toolchain. Firebase is already connected to project `vetaware-ai-a4` for Android and Web. Keep the local Firebase configuration files in place; do not rerun `flutterfire configure` for normal development.

```powershell
flutter pub get
flutter run -d chrome
```

Use `flutter run` to target an attached device. Android SDK command-line tools are required for Android builds.

## Checks

```powershell
flutter analyze
flutter test
flutter build web --release --no-wasm-dry-run
flutter build apk --debug
```

Firestore rules tests run against the local emulator; see [TESTING_AND_ACCEPTANCE.md](docs/TESTING_AND_ACCEPTANCE.md).

## Firebase rules and provider setup

Read [FIREBASE_EXISTING_SETUP.md](docs/FIREBASE_EXISTING_SETUP.md), [FIRESTORE_SECURITY.md](docs/FIRESTORE_SECURITY.md) and [VETERINARIAN_APPROVAL_GUIDE.md](docs/VETERINARIAN_APPROVAL_GUIDE.md). Rules and indexes are source-controlled but are not deployed by this branch. A trusted administrator must verify provider credentials and create approved provider and availability documents before booking can be used with real clinics.

## Limitations and recording guidance

This version does not provide payments, telemedicine, prescriptions, emergency dispatch, maps, SMS/WhatsApp automation, push notifications, ratings, or an AI diagnosis. In-app appointment reminders require opening the app. Vet approval and real profile/slot seed data require a trusted administrator. Real-device auth, camera, timezone and Android behavior still require manual verification.

For a demo recording, use a test Firebase account and test pet data, show sign-up/sign-in, pet CRUD, health history/reminders and guided triage. Do not expose real user information or Firebase configuration. Appointment booking can be demonstrated only after an administrator has configured an actual verified test provider and slots.
