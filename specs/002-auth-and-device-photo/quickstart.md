# Quickstart and Verification: Authentication and Pet Photos

## Correct Branch

Run the app from `assignment-3-work`, not `main`. PR #3 and the earlier image-picker change were merged into `assignment-3-work`; `main` is intentionally preserved as the older Assignment 2 baseline.

## Update Local Checkout

```powershell
cd D:\vet_aware_ai_A3_clean
git fetch origin
git switch assignment-3-work
git pull --ff-only origin assignment-3-work
git rev-parse --abbrev-ref HEAD
git rev-parse HEAD
flutter pub get
```

The commit must match the current `origin/assignment-3-work` tip before testing.

## Run

```powershell
flutter run -d chrome
```

The current feature must be present on `assignment-3-work`. Do not run the app from `main`; `main` remains the Assignment 2 baseline. The final merged commit SHA will be the new tip of `assignment-3-work` after PR #4 is merged.

## Authentication Test

1. From Welcome, choose Get Started, then Continue to open the Sign In form.
2. Press Sign In with both fields empty. Confirm the form shows errors and stays on Login.
3. Enter a valid-looking but never-registered email and an eight-character password. Confirm the account-not-found error appears; do not enter Home.
4. Open Sign Up, register a new name, email and matching password.
5. Confirm registration succeeds and Home opens.
6. Open Profile and Log Out.
7. Sign in using the registered email and correct password; confirm Home opens.
8. Log out again and try the same email with a wrong password; confirm Login rejects it.
9. Restart the app and note that the account no longer exists: this is the specified in-memory A3 behavior, not persistent authentication.

## Computer Photo Test

1. Navigate to My Pets.
2. Click the plus button, then the large Add Pet button to open the form sheet.
3. Click the visible **Choose photo from computer** button inside the Add Pet form sheet. Chrome's file picker must open; it is an explicit OutlinedButton, not a decorative card.
4. Select a JPG or PNG image. Confirm a thumbnail preview appears and the button changes to **Change photo**.
5. Enter a pet name, breed and valid age; save the form.
6. Confirm the new PetCard shows the chosen image.
7. Open that pet's profile and confirm the same image appears there.
8. Refresh/restart the app and confirm the image is gone, because A3 intentionally does not persist image bytes.

## Automated Verification

```powershell
flutter analyze
flutter test --reporter expanded
flutter build web --release
```

## Scope Notes

This is local demo authentication only. It does not provide secure server-side authentication or accounts that survive restart. That requires a later backend/Firebase implementation. Selected images are held in app memory only.
