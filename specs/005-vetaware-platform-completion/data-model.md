# Data model and security boundaries

- Existing pet: `users/{uid}/pets/{petId}` (legacy fields retained).
- Owner profile: `users/{uid}`; editable display name, phone and area only.
- Health record: `users/{uid}/pets/{petId}/healthRecords/{recordId}`.
- Triage assessment: `users/{uid}/pets/{petId}/healthAssessments/{assessmentId}`.
- Reminder: `users/{uid}/reminders/{reminderId}`.
- Provider application: `veterinarianApplications/{uid}`; applicant cannot approve or publish a provider.
- Approved public provider: `veterinarians/{vetId}`; `ownerUid`, `isVerified`, `isActive` are administrator-controlled.
- Availability: `veterinarians/{vetId}/availabilitySlots/{slotId}`.
- Appointment: `appointments/{appointmentId}` with owner, pet, provider and slot identifiers plus display snapshots.

New dates use Firestore Timestamp. New owner/profile timestamps use server timestamps. Firebase UID is always read from Auth; clients may not choose a different owner UID.
