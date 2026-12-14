# Firestore security contract

Rules use default deny outside explicit matches. They retain owner-only access to the existing pet path and keep Firebase configuration local. Do not deploy these rules without a trusted administrator reviewing their impact against current data.

| Data | Read | Write |
|---|---|---|
| Profile, pets, health records, assessments, reminders | Authenticated owner only | Owner fields only; UID derived from Auth; protected fields cannot be changed |
| Veterinarian application | Applicant only | Applicant may submit/edit permitted fields; cannot approve or publish a profile |
| Directory/provider profile | Verified active public profile; linked provider can read their own | Only linked approved provider may change allowlisted public fields; verification and owner link are immutable to clients |
| Availability | Provider sees own slots; public owners see available slots only | Linked provider creates 30-minute slots; transaction paths reserve/release them with matching appointment state |
| Appointment | Owner or linked provider for that vet only | Owner creates request for own pet and available slot; owner/provider status transitions are finite and restricted |

Booking writes appointment, reserves the slot and creates one reminder in a Firestore transaction. Provider acceptance changes the slot to booked in the same transaction. Rejection/cancellation changes the appointment and releases the slot. Rules use `getAfter()` checks for those linked writes. Completed/no-show outcomes are allowed only after the scheduled end time.

Run local rules checks with:

```powershell
firebase emulators:exec --only firestore --project demo-vetaware-ai "npm --prefix rules-tests test"
```

After reviewing tests and rules, an authorized administrator can deploy them with the command in `FIREBASE_EXISTING_SETUP.md`. This implementation does not deploy them.
