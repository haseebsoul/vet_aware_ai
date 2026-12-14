# A4 Verification Quickstart

Run commands from the local project root on the \`assignment-4-work\` branch.

## 1. Update and resolve

\`\`\`powershell
git switch assignment-4-work
git pull --ff-only origin assignment-4-work
flutter pub get
\`\`\`

Confirm local Firebase configuration exists (these files are intentionally ignored):

\`\`\`powershell
Test-Path .\\lib\\firebase_options.dart
Test-Path .\\android\\app\\google-services.json
\`\`\`

Both should return \`True\`.

## 2. Automated checks

\`\`\`powershell
flutter test
flutter analyze
flutter build web --debug --no-wasm-dry-run
\`\`\`

Record the full output and exit status. Do not report any command as passed unless it exits successfully. GitHub Actions also runs these checks on both Ubuntu and Windows for pushes to `assignment-4-work`; the workflow uses a compile-only placeholder because real FlutterFire configuration is deliberately not tracked.

## 3. Live smoke test

\`\`\`powershell
flutter run -d chrome
\`\`\`

1. Register a new test email/password account.
2. Add a pet with name, breed, age, notes, and a camera/gallery photo.
3. Confirm that the pet appears in My Pets and that the Firestore console contains \`users/{uid}/pets/{petId}\`.
4. Search by name, breed, and a note.
5. Edit the pet and verify the Firestore document updates.
6. Refresh/restart the app and confirm that the session, pet, photo, and last search query restore.
7. Delete the pet and confirm the Firestore document disappears.
8. Use a second test account and confirm it cannot see the first account's pet records.

## 4. Security rules

The user confirmed that rules were deployed successfully. If \`firestore.rules\` changes later, redeploy with:

\`\`\`powershell
firebase deploy --only firestore:rules --project vetaware-ai-a4
\`\`\`

## 5. Final tag

After all automated checks and the live smoke test succeed, update the A4 annotated tag to the final verified commit and push it. Do not move the tag before verification.
