# Administrator veterinarian approval guide

Provider verification is an external administrative action. Never let the applicant approve themselves or set `isVerified`, `isActive`, or `ownerUid` from the client.

1. Review the pending `veterinarianApplications/{uid}` document and independently verify professional identity, license and clinic details through trusted channels.
2. Confirm the applicant Firebase UID from the authenticated application, not an email supplied in a form.
3. In Firebase Console, create a unique `veterinarians/{vetId}` document with the approved profile fields below. Set `ownerUid` to that verified UID, `isVerified: true`, and `isActive: true` only after verification.
4. Optionally update `veterinarianApplications/{uid}.applicationStatus` to `approved` using the trusted Console. Applicant rules do not allow this change.
5. Ask the provider to sign in again and add actual availability. The directory remains empty until a real provider record exists.

Example only; all values are fictional placeholders:

```json
{
  "ownerUid": "FIREBASE_UID_OF_VERIFIED_APPLICANT",
  "displayName": "Dr. Example Name",
  "clinicName": "Example Veterinary Practice",
  "bio": "Administrator-verified public profile text.",
  "qualifications": "Verified qualification text",
  "experienceYears": 5,
  "specialties": ["General practice"],
  "services": ["Consultation"],
  "speciesAccepted": ["dog", "cat"],
  "city": "Example City",
  "area": "Example Area",
  "address": "Verified public clinic address",
  "phone": "Verified public phone number",
  "email": "verified-public@example.invalid",
  "isVerified": true,
  "isActive": true,
  "createdAt": "Firestore server timestamp",
  "updatedAt": "Firestore server timestamp"
}
```

Do not copy these placeholders into production. Do not add private credentials, identity scans, or license images to Firestore. License numbers in applications are restricted to the applicant and administrators. Deactivate a provider by setting `isActive: false` in trusted Console administration.
