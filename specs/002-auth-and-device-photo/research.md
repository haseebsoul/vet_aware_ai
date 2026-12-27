# Research: Demo Authentication and Device Pet Photos

**Date**: 2026-12-12  
**Baseline**: `assignment-3-work` after PR #3 merge, commit `b302c58893bf9505384c5085f6a45ceaf8deb03a`.

## Repository Diagnosis

- PR #3 was merged into `assignment-3-work`, not `main`. The current `main` branch still contains the earlier login implementation, no `image_picker` dependency, and the hard-coded default pet image. Launching from `main` therefore cannot show the PR #3 behavior.
- `assignment-3-work` contains local email/password format validation and the image-picker package. However, the Sign In handler navigates to `/home` after format validation only; it does not check a registered account or password.
- The Sign Up handler validates its fields and then navigates to `/home`; it does not save account details anywhere.
- The initial photo panel was styled as a tap-able tile inside the second Add Pet bottom sheet, not as a clearly labelled device-selection button. The user could reasonably miss it while looking at the first Add Pet page.
- `main.dart` exposes the main application routes without an authentication gate.
- `ProfileScreen`'s Log Out control navigates to Welcome but does not clear any authentication state because none exists.
- `Pet.imageBytes` is already present on the A3 branch and the model/card/profile changes render selected bytes. The new spec preserves that data path and strengthens the explicit picker affordance and testability.

## Decisions

1. Implement a small in-memory `LocalAuthService` that registers an email/name/password record, authenticates only exact matching registered credentials, tracks the current user, and supports logout. Normalize email addresses to lowercase and trim whitespace.
2. This is deliberately session-local demo authentication. Account data is not written to disk, password reset or verification is not simulated, and the UI clearly identifies the limitation.
3. Guard the named main routes in `main.dart`. A direct attempt to open Home, Pets, Check, Learn, Profile, or Pet Profile without a signed-in user returns the Login screen.
4. Make Sign Up auto-sign-in after successful registration. Duplicate emails return to the form with a visible error.
5. Replace the photo tile with an explicit `OutlinedButton.icon` labelled **Choose photo from computer** / **Change photo** and a preview. Keep image bytes on Pet; keep bundled asset paths for sample pets.
6. Add an injectable image-bytes picker callback to the Add Pet route solely to make the byte-selection data flow testable without invoking a real OS file dialog in widget tests. Production uses `ImagePicker().pickImage(source: ImageSource.gallery)`.

## Alternatives Considered

- **Firebase Auth or remote backend**: rejected for this A3 correction because the existing assignment constitution explicitly excludes Firebase, networking, and persistence. It would move work into the next assignment and add platform/configuration steps.
- **Format-only validation**: rejected because it lets any plausible email/password through and does not prove an account was registered.
- **Store accounts in local persistent storage**: rejected because A3 explicitly uses process-memory data only.
- **Keep the photo tile as a decoration**: rejected because it does not make the file action obvious. A named button plus visible preview is clearer and directly verifiable.
- **Use a second file-picker dependency**: rejected because `image_picker` is already on the A3 branch and supports the Web file chooser.

## Compatibility

- Retain Flutter 3.47.5 and the existing image_picker 1.2.4 constraint.
- No new database, service endpoint, native platform configuration, or additional runtime dependency is required.
