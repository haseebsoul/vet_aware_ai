# Tasks: Demo Authentication and Device Pet Photos

**Input**: `spec.md`, `plan.md`, `research.md`, and `data-model.md`  
**Branch**: `002-auth-device-photo`

## Phase 1 — Tests first

- [x] T001 Add unit tests for account creation, email normalization, duplicate account rejection, credential matching, wrong-password rejection, and logout in `test/local_auth_service_test.dart`.
- [x] T002 Add widget tests that prove empty/malformed credentials and unregistered/wrong credentials never reach Home in `test/auth_validation_test.dart`.
- [x] T003 Add a route-guard test proving a signed-out user cannot open `/home` directly in `test/auth_guard_test.dart`.
- [x] T004 Add a pet photo flow test for visible device-picker button, selected-image preview, returning bytes with the Pet, and rendering them in list/profile in `test/pet_photo_test.dart`.

## Phase 2 — User Story 1: Session-local authentication

- [x] T005 Implement `LocalAuthService.register(displayName, email, password)`, `signIn(email, password)`, `signOut()`, `currentUser`, and an explicit test reset in `lib/services/local_auth_service.dart`.
- [x] T006 Protect `/home`, `/pets`, `/check`, `/learn`, `/profile`, and `/pet-profile` in `lib/main.dart`.
- [x] T007 Wire `LoginScreen` to validate input and call `LocalAuthService.signIn`; show errors without navigating for unknown accounts/wrong passwords.
- [x] T008 Wire `SignUpScreen` to register a unique account, reject duplicate emails, and navigate to Home only after registration succeeds.
- [x] T009 Update `ProfileScreen` to show the signed-in display name/email and clear the session on Logout.

## Phase 3 — User Story 2: Device photo selection

- [x] T010 Add an injectable `Future<Uint8List?> Function()` callback to My Pets → Add Pet → photo form, while using `ImagePicker` by default in production.
- [x] T011 Replace the decorative photo tile with an explicit `OutlinedButton.icon` labelled **Choose photo from computer**, show a preview and allow changing the image.
- [x] T012 Reject empty and images over 8 MB; show user feedback if the picker fails or is cancelled.
- [x] T013 Ensure selected bytes are kept in the returned Pet and rendered in PetCard and Pet Profile; keep bundled assets for seeded pets.

## Phase 4 — Verification and closure

- [x] T014 Run focused tests and confirm each new test failed before its production behavior was implemented.
- [x] T015 Run `flutter analyze`, `flutter test --reporter expanded`, and `flutter build web --release`.
- [ ] T016 Manual browser verification remains for the user's own Chrome session: empty sign-in blocked, register account, logout, correct sign-in accepted, wrong sign-in rejected, open Add Pet, activate the explicit computer-photo button, select an image, preview, save, and verify the image in list and profile. Automated CI covers widget behavior but cannot physically operate the user's browser file dialog.
- [x] T017 Review the diff to confirm no changes to `main`, no data persistence, and no extra dependencies.

## Final Status

Implementation and automated verification tasks T001–T015 and T017 are complete. GitHub Actions run `49019762486` on commit `bdce3622dc9becb85f2b69a5685e126c0487249e` passed Flutter analysis, all 25 widget/unit tests, and the Web release build. T016 remains as a manual Chrome file-dialog check after this PR is merged into `assignment-3-work`.
