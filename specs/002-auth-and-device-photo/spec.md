# Feature Specification: Demo Authentication and Device Pet Photos

**Feature Branch**: `002-auth-device-photo`  
**Created**: 2026-12-12  
**Status**: Implemented; automated CI passed; one manual browser file-dialog check remains  
**Input**: User-reported defects after Assignment 3 integration; implement a verifiable sign-up/sign-in flow and an explicit local computer photo picker without adding Assignment 4 persistence.

## Intent

The user must not enter the main application by pressing Sign In with blank fields, arbitrary credentials, or an account that has never been registered. The user must be able to choose an image file from the computer while adding a pet, preview it, and see that exact image on the pet card and pet profile.

## Scope

This feature extends the completed A3 branch only. It retains the existing Welcome/Login/Sign Up screens, five-tab navigation, Pet list, Add Pet bottom sheet, Pet model flow, and profile layout.

### Goals

1. Sign Up validates name, email, password, and confirmation, then creates a session-local account.
2. Sign In validates input and authenticates only a previously registered account with the matching password.
3. Protected main routes cannot be opened without an authenticated session.
4. Logout clears the signed-in session but keeps the session-local account available for another sign-in until the app process exits.
5. Add Pet displays a clearly labelled **Choose photo from computer** control in the form, invokes the operating-system/browser image chooser, previews the selected image, and returns the bytes with the Pet object.
6. PetCard and Pet Profile display the selected image bytes when present and continue to use existing bundled assets for seeded pets.
7. Automated tests cover authentication behavior, route protection, and the selected-image data flow.

### Explicit non-goals

- No Firebase, database, HTTP service, cloud storage, remote user registration, or persistent local credential store.
- No password recovery, email verification, OAuth, Google/Facebook/Apple sign-in, or multi-device sessions.
- No persistent photo storage. Selected image bytes remain in process memory and are lost after the app restarts.
- No redesign of the app's established cream/mint/teal screens or navigation architecture.
- No changes to the `main` branch.

## User Stories and Acceptance Criteria

### US1 — Register and sign in (P1)

As a new user, I can register an account and later sign in with those credentials during the current app session.

**Acceptance scenarios**
1. Given no account exists, when Sign In is pressed with empty fields, the form displays required-field errors and does not open the dashboard.
2. Given malformed email or a password shorter than eight characters, when Sign In is pressed, validation errors appear and navigation is blocked.
3. Given an email not registered in the current app session, when valid-looking credentials are submitted, Sign In is rejected with a clear message.
4. Given a registered email, when an incorrect password is submitted, Sign In is rejected.
5. Given a registered email and its matching password, when Sign In is submitted, the user is signed in and the dashboard opens.
6. Given a new email, when the complete Sign Up form is submitted with matching valid passwords, the account is created and the user is signed in.
7. Given an email already registered in the current session, Sign Up is rejected and does not overwrite the existing account.
8. Given the user logs out, protected routes are blocked. The account can still be used to sign in again until the app process restarts.
9. Given the app process restarts, the in-memory accounts are cleared and a new account must be registered.

### US2 — Choose and display a pet photo (P1)

As a pet owner, I can select an image from my computer while adding a pet and see that image throughout the pet list and profile.

**Acceptance scenarios**
1. Given the Add Pet form is open, the user sees a visible **Choose photo from computer** button before the required fields.
2. When the user activates that button, the browser/device image chooser opens.
3. When the user selects a valid image, a preview appears and the button changes to **Change photo**.
4. When the user saves the pet, the returned Pet contains the selected image bytes.
5. The newly added PetCard and Pet Profile render those bytes; existing seeded pets continue to render bundled assets.
6. Cancelling the picker leaves the form usable with its default image.
7. Empty/invalid selection and images larger than 8 MB are rejected with visible feedback.

## Constraints

- Flutter stable 3.47.5; Dart SDK constraint remains `^3.13.4`.
- Keep the existing `image_picker: ^1.2.4` dependency already introduced on the A3 branch; do not add another picker package.
- Credential records and signed-in state are process-memory only. The app must label this as demo authentication.
- A3's in-memory data rule remains in force; no persistence or external service is introduced.
- Preserve the Assignment 2 baseline on `main`.

## Risks and Notes

- This is functional local/demo authentication, not secure production authentication. A backend or Firebase Auth is required for accounts that survive restarts and for secure credential handling.
- `image_picker` on Flutter Web opens the browser file selection dialog; the selected bytes are available to the Flutter app in memory.
- A successful CI Web build does not by itself prove the browser file chooser UX; that interaction must be checked once in Chrome after checkout.
