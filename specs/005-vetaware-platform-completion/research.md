# Decisions

- Reuse Firebase Auth, Firestore, existing `PetRepository`, existing theme and route/shell conventions.
- No new Firebase product, Storage, Cloud Functions, notifications provider or package is required for the first version.
- Provider approval is manual in Firebase Console; client state is never trusted for privileges.
- Appointment status and slot state are one transaction boundary. A confirmed slot remains unavailable until the appointment is terminal; cancellation/rejection releases it.
- Red-flag triage guidance is deterministic, deliberately conservative and described as a guided health check.
- The checked out Android SDK lacks command-line tools; web is available. An Android build will be attempted and reported honestly.
