# Testing and acceptance

## Automated commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-wasm-dry-run
flutter build apk --debug
firebase emulators:exec --only firestore --project demo-vetaware-ai "npm --prefix rules-tests test"
```

The emulator uses only the local demo project ID and fake users/documents. It does not connect to the live Firebase project or require service credentials. Android build/runtime availability depends on local Android SDK tools and a device/emulator.

## Manual test matrix

| Area | Scenario |
|---|---|
| Auth/profile | Register, sign out/in, restart, profile update, password reset, protected routes |
| Pet | Add with/without photo, edit, search, favorite persistence, delete with and without linked history |
| Provider | Empty directory; applicant sees pending; applicant cannot self-approve; only admin-seeded verified active provider appears |
| Booking | Add a real test slot, request with own pet, attempt concurrent second request, accept/reject, owner cancellation, provider cancellation and post-visit outcome |
| Health/reminders | Create/edit/delete history, linked due reminder, mark complete/dismiss, inspect pet-specific view |
| Triage | Each emergency flag, persistent/severe non-emergency, saved/reopened assessment; never show diagnosis or medication advice |
| Platforms | Test browser back/session, Android photo picker, timezone display and narrow-screen keyboard handling |

No live Firebase deployment, real veterinarian approval, real-provider booking, or real-device runtime test is claimed by the source implementation alone.
