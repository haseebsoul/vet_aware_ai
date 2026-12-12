# Tasks: Demo Authentication and Device Pet Photos

**Input**: `spec.md`, `plan.md`, `research.md`, and `data-model.md`  
**Branch**: `002-auth-device-photo`

## Phase 1 — Tests first

- [ ] T001 Add unit tests for account creation, email normalization, duplicate account rejection, credential matching, wrong-password rejection, and logout in `test/local_auth_service_test.dart`.
- [ ] T002 Add widget tests that prove empty/malformed credentials and unregistered/wrong credentials never reach Home in `test/auth_validation_test.dart`.
- [ ] T003 Add a route-guard test proving a signed-out user cannot open `/home` directly in `test/auth_guard_test.dart`.
- [ ] T004 Add a pet photo flow test for visible device-picker button, selected-image preview, returning bytes with the Pet, and rendering them in list/profile in `test/pet_photo_test.dart`.

## Phase 2 — User Story 1: Session-local authentication

- [ ] T005 Implement `LocalAuthService.register(displayName, email, password)`, `signIn(email, password)`, `signOut()`, `currentUser`, and an explicit test reset in `lib/services/local_auth_service.dart`.
- [ ] T006 Protect `/home`, `/pets`, `/check`, `/learn`, `/profile`, and `/pet-profile` in `lib/main.dart`.
- [ ] T007 Wire `LoginScreen` to validate input and call `LocalAuthService.signIn`; show errors without navigating for unknown accounts/wrong passwords.
- [ ] T008 Wire `SignUpScreen` to register a unique account, reject duplicate emails, and navigate to Home only after registration succeeds.
- [ ] T009 Update `ProfileScreen` to show the signed-in display name/email and clear the session on Logout.

## Phase 3 — User Story 2: Device photo selection

- [ ] T010 Add an injectable `Future<Uint8List?> Function()` callback to My Pets → Add Pet → photo form, while using `ImagePicker` by default in production.
- [ ] T011 Replace the decorative photo tile with an explicit `OutlinedButton.icon` labelled **Choose photo from computer**, show a preview and allow changing the image.
- [ ] T012 Reject empty and images over 8 MB; show user feedback if the picker fails or is cancelled.
- [ ] T013 Ensure selected bytes are kept in the returned Pet and rendered in PetCard and Pet Profile; keep bundled assets for seeded pets.

## Phase 4 — Verification and closure

- [ ] T014 Run focused tests and confirm each new test failed before its production behavior was implemented.
- [ ] T015 Run `flutter analyze`, `flutter test --reporter expanded`, and `flutter build web --release`.
- [ ] T016 Manually verify the exact `assignment-3-work` build in Chrome: empty sign-in blocked, register account, logout, correct sign-in accepted, wrong sign-in rejected, open Add Pet, select a computer image, preview, save, see image in list and profile.
- [ ] T017 Review the diff to confirm no changes to `main`, no data persistence, and no extra dependencies.

## Final Status

Implementation tasks are complete only after the CI analyze/test/build workflow passes and the browser photo picker is manually verified on the exact merged A3 branch.
