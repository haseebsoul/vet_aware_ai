# VetAware AI — Assignment 4 setup

## Branch
Work on \`assignment-4-work\`. Do not merge these changes into \`main\` or \`assignment-3-work\` until the group has reviewed them.

## Firebase project
- Project ID: \`vetaware-ai-a4\`
- Platforms: Android and Web
- Authentication provider: Email/Password
- Firestore database: \`(default)\`, region \`asia-south1\`
- Storage is intentionally not used. Pet photos are resized/compressed and stored as Base64 in the pet document.

## Configure a new team member's machine
Run from the project root:

\`\`\`powershell
firebase login
dart pub global activate flutterfire_cli
$env:Path += ";$env:LOCALAPPDATA\\Pub\\Cache\\bin"
flutterfire configure --project=vetaware-ai-a4 --platforms=android,web
flutter pub get
\`\`\`

FlutterFire generates \`lib/firebase_options.dart\` and \`android/app/google-services.json\`. Both files are machine-specific configuration and are excluded from Git. Never commit them. The generated Android configuration is local-only on each machine. The Android application ID is \`com.example.vet_aware_ai\`.

## Authentication and database
Enable Email/Password in Firebase Authentication. Create the Cloud Firestore default database in \`asia-south1\`. Deploy the included ownership rules from a Firebase CLI session with project access:

\`\`\`powershell
firebase deploy --only firestore:rules --project vetaware-ai-a4
\`\`\`

The rules allow a signed-in user to read and modify only \`users/{theirAuthUid}/pets/{petId}\`. Do not use Firebase's temporary test-mode rules for submission.

## Local verification
\`\`\`powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
\`\`\`

The app starts at Welcome when signed out and opens the authenticated home after Firebase restores an existing session. The My Pets screen streams the signed-in user's Firestore documents. Search text is saved per account with SharedPreferences.

## Photo size
Pet images are resized and JPEG-compressed to at most 560 KiB before Base64 encoding. This leaves room for the Base64 expansion and pet fields under Firestore's 1 MiB document limit.

## Submission evidence
Record create, read, search, update, delete and app restart persistence. Capture the Firestore path for at least one signed-in user's pet record. Include this setup note in the submission archive.
