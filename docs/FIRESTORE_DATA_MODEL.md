# Firestore data model

All client-side ownership derives from `FirebaseAuth.instance.currentUser.uid`. New dates use Firestore `Timestamp`; server audit times use `FieldValue.serverTimestamp()`. The pet reader continues accepting legacy optional fields and prior timestamp strings.

| Path | Owner / purpose | Main fields |
|---|---|---|
| `users/{uid}` | Private owner profile | `displayName`, `email`, `phone`, `city`, `area`, `createdAt`, `updatedAt` |
| `users/{uid}/pets/{petId}` | Existing pet contract, preserved | Existing `name`, `nameLower`, `breed`, `breedLower`, `age`, `imagePath`, `imageBase64`, `isVaccinated`, `notes`, `ownerUid`, timestamps; optional `isFavorite` |
| `users/{uid}/pets/{petId}/healthRecords/{recordId}` | Owner-entered history | `type`, `title`, `description`, `recordedAt`, optional `dueAt` and medication text fields, `createdByUid`, timestamps |
| `users/{uid}/pets/{petId}/healthAssessments/{assessmentId}` | Saved guided check | `symptoms`, `durationDays`, `severity`, `notes`, `urgency`, `explanation`, `createdAt` |
| `users/{uid}/reminders/{reminderId}` | Persistent owner reminder | `ownerUid`, optional `petId`, `title`, `description`, `type`, `dueAt`, `status`, optional `sourceRecordId` / `appointmentId`, timestamps |
| `veterinarianApplications/{uid}` | One application per applicant | `applicantUid`, applicant/practice details, optional license number, `applicationStatus`, timestamps |
| `veterinarians/{vetId}` | Public directory profile | Admin-controlled `ownerUid`, `isVerified`, `isActive`; public profile fields and optional opening hours/fee |
| `veterinarians/{vetId}/availabilitySlots/{slotId}` | Provider schedule | UTC `startAt` / `endAt`, 30-minute `available` / `reserved` / `booked` / `unavailable`, optional appointment/owner links, timestamps |
| `appointments/{appointmentId}` | Cross-owner/provider visit request | owner, pet, vet and slot IDs; pet/vet/clinic snapshots; reason/notes; status, provider response and timestamps |

Profile role flags are intentionally absent. A verified provider is discovered by an admin-created `veterinarians` document linked through `ownerUid`. Appointment reminders use deterministic IDs `appointment_{appointmentId}`; health-record reminders use `record_{recordId}` to prevent duplicate linked reminders.
