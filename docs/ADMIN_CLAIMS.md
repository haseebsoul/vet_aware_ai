# Administrator custom claims

The app currently keeps a legacy Firestore role fallback so the Spark
project can continue to authorize its existing admin account without
Cloud Functions. The backend source also supports `admin: true` custom
claims, but callable deployment is not available under the project's
zero-paid Firebase Spark constraint.

## Bootstrap an admin claim (Spark-compatible)

1. In Firebase Console, identify the intended administrator's Firebase
   Authentication UID.
2. In Firestore, verify that `users/{uid}` belongs to that same person.
   Set only that document's `role` field to `admin`. Do not edit any
   other user document.
3. On a trusted local machine, obtain a service-account JSON file for
   project `vetaware-ai-a4`. Store it outside this repository. Never
   commit it, upload it, or paste its contents into chat.
4. Install the existing Functions dependencies:
   `npm --prefix functions install`.
5. Set `GOOGLE_APPLICATION_CREDENTIALS` to the external JSON file path
   in the local terminal, then run:

   ```powershell
   $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\\secure\\vetaware-ai-a4-admin.json"
   npm --prefix functions run grant-admin-claim -- --uid YOUR_FIREBASE_UID --confirm
   ```

6. Sign out and back in (or force-refresh the ID token). Verify that the
   account can still access the admin dashboard.

Run the script once for each account that is granted the `admin` Firestore role while callable Functions are unavailable. The script refuses to run without a UID, the explicit `--confirm` flag,
a service-account credential path, an existing Auth user, and an
existing `users/{uid}` document whose role is already `admin`. It
preserves unrelated custom claims and changes no other user's data.

## Important limitations

- This grants the Auth custom claim; it does not deploy Cloud Functions.
- The admin UI now prefers the `updateUserRole` and `verifyDoctor` callables.
  If those callables are unavailable on Spark, it falls back to Firestore
  role writes and explicitly reports that custom claims were not updated.
  Use this script for each promoted admin until the callable is deployed.
- Do not remove the legacy Firestore role fallback from
  `firestore.rules` until all required claims have been granted and
  tested. Removing it prematurely can lock out the admin account.
- Never grant admin claims to a test/demo account or a user whose
  identity has not been independently confirmed.
