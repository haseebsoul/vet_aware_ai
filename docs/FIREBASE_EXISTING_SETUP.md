# Existing Firebase setup

The application already uses Firebase project `vetaware-ai-a4`, Firebase Authentication email/password and the default Cloud Firestore database in `asia-south1`. Android and Web are configured. This feature does not require a new Firebase project, Firebase product or Storage bucket.

The local-only files `lib/firebase_options.dart` and `android/app/google-services.json` are ignored by Git. Keep the existing files in place and do not print, regenerate, commit or share their contents. Do not run `flutterfire configure` for routine work.

After reviewing `firestore.rules` and `firestore.indexes.json`, a trusted Firebase administrator may deploy only those Firestore configuration files:

```powershell
firebase use vetaware-ai-a4
firebase deploy --only firestore:rules,firestore:indexes --project vetaware-ai-a4
```

These commands change live Firestore authorization and index state. They are documentation only; no live deployment was performed by this implementation. If the Firebase CLI is not authenticated or the project alias is unavailable, an administrator must authenticate and select the already-connected project before deployment. Do not change the project ID or platform app identities.
