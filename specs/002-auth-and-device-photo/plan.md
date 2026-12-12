# Implementation Plan: Demo Authentication and Device Pet Photos

**Branch**: `002-auth-device-photo` | **Date**: 2026-12-12 | **Spec**: `spec.md`

## Goal

Make the Welcome → Sign In / Sign Up → protected app flow genuinely verify session-local accounts, and expose a clear computer image picker that previews and carries selected bytes into pet list/profile views.

## Architecture

Keep the current Flutter route and widget structure. Add a small `LocalAuthService` with an in-memory user map and current-user state; protect the named app routes at the route table boundary. Reuse the existing `image_picker` package and existing `Pet.imageBytes` property, making the image selection callback injectable for widget testing.

## Technical Context

- Flutter stable 3.47.5; Dart SDK `^3.13.4`.
- Runtime dependencies: existing `image_picker: ^1.2.4`; no further dependency additions.
- Storage: process-memory only for credentials, session and selected image bytes.
- Testing: Flutter unit/widget tests under `test/`; existing CI runs analyze, test and release web build.
- Main branch: untouched; target base remains `assignment-3-work`.

## Constitution Check

- No Firebase, database, HTTP API or persistent storage: **PASS**.
- Existing A3 branch and app layout reused: **PASS**.
- Existing `image_picker` reused; no second picker dependency: **PASS**.
- Only authenticated users reach main named routes: **required**.
- Sign In checks a registered account and matching password: **required**.
- Sign Up creates a unique in-memory account and starts its session: **required**.
- Add Pet exposes a visible computer picker button and preview: **required**.
- Photo bytes reach PetCard and Pet Profile: **required**.
- Existing Pet list/add/detail/back/navigation behavior remains passing: **required**.
- `main` branch remains untouched: **PASS**.

## Repository Map

| File | Responsibility |
|---|---|
| `lib/services/local_auth_service.dart` | In-memory registration, credential verification, current user, logout |
| `lib/main.dart` | Guard all named application routes |
| `lib/screens/login_screen.dart` | Local field validation plus registered-account authentication |
| `lib/screens/sign_up_screen.dart` | Validated registration, duplicate-email feedback, auto sign-in |
| `lib/screens/profile_screen.dart` | Display current user and clear session at logout |
| `lib/screens/add_pet_screen.dart` | Explicit computer image selection, preview, size checks, injectable picker callback |
| `lib/screens/my_pets_screen.dart` | Pass testable image-picker callback into AddPetScreen |
| `lib/models/pet.dart` | Preserve optional selected image bytes |
| `lib/widgets/pet_card.dart` | Render selected bytes or fallback asset |
| `lib/screens/pet_detail_screen.dart` | Render same selected image bytes in profile |
| `test/local_auth_service_test.dart` | Account registration, duplicate rejection, exact credential verification, logout |
| `test/auth_validation_test.dart` | Form errors, unknown-account and wrong-password rejection, successful sign-in/signup |
| `test/auth_guard_test.dart` | Protected routes redirect to login when signed out |
| `test/pet_photo_test.dart` | Visible picker, preview, bytes returned with Pet, list/profile image rendering |
| `.specify/memory/constitution.md` | Clarify allowed demo-auth/photo-picker exception to A3 constraints |
| `specs/002-auth-and-device-photo/*` | Spec Kit artifacts and verification instructions |

## Implementation Sequence

1. Add failing tests for LocalAuthService registration, login, duplicate email, logout, route protection, and pet photo data flow.
2. Run the focused tests to confirm failure against the current behavior.
3. Implement LocalAuthService and protect named main routes.
4. Wire login/sign-up screens to the service and clear session on logout.
5. Make the Add Pet picker control explicit and inject the picker callback for widget tests.
6. Verify selected bytes render in cards and profiles while seeded pets still use asset images.
7. Run full analyze, tests and Web release build. Manually verify in Chrome using the exact branch commit.

## Review Focus

- User presses Sign In with empty fields: errors appear and navigation is blocked.
- User enters valid-looking but unregistered credentials: authentication fails.
- User enters a correct email but wrong password: authentication fails.
- A signed-out user opens `/home` directly: Login is shown.
- User cancels or selects a too-large/empty image: no invalid Pet is saved.
- User adds a selected image: the same bytes render in PetCard and Pet Profile.

## Verification Commands

```powershell
flutter pub get
flutter analyze
flutter test --reporter expanded
flutter build web --release
```


## Implementation and Verification Result

- **Verified branch**: `002-auth-device-photo`
- **Verified head commit**: `bdce3622dc9becb85f2b69a5685e126c0487249e`
- **Pull request**: [#4](https://github.com/haseebsoul/vet_aware_ai/pull/4), targeting `assignment-3-work`
- **GitHub Actions**: [Run 49019762486](https://github.com/haseebsoul/vet_aware_ai/actions/runs/49019762486) — completed successfully.
- **flutter analyze**: No issues found.
- **flutter test --reporter expanded**: All 25 tests passed, including registration, account matching, incorrect password, route guarding, photo selection/preview and PetCard/profile image flow.
- **flutter build web --release**: Built `build/web` successfully.
- **Not claimed as automated**: Opening the actual native Chrome file-selection dialog and choosing a real user file must still be confirmed once in the user's browser after the merge.
