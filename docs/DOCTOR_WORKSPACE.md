# Doctor workspace: consultations, follow-ups, availability

Added 2026-12-21 for the three FAIL sections in
`docs/DOCTOR_DASHBOARD_AUDIT.md`. Code:
`lib/services/doctor_workspace_service.dart` (logic + Firestore +
on-device sample store), `lib/screens/doctor_workspace_tabs.dart`
(UI), wired into `lib/screens/doctor_dashboard_screen.dart`
(Consults and Follow-ups tabs; availability editor in Profile).

## Real mode (role `doctor`, demo mode off)

- **Consultations** — Firestore `consultations` where
  `doctorId == uid`. Created from a confirmed case (mode: in person /
  telehealth / phone; start now or schedule). Status flow
  `scheduled → inProgress → completed` (outcome + notes captured),
  plus `cancelled` / `noShow`. Completing also marks the linked
  appointment completed and offers a follow-up.
- **Follow-ups** — Firestore `followUps` where `doctorId == uid`.
  Created from the Follow-ups tab, after completing a case, or after
  completing a consultation. Grouped overdue / due today / upcoming /
  done; actions: mark done, booked, reschedule, cancel, delete.
- **Availability** — editor in Profile: working days + hours, slot
  length (15/30/45/60 min), blocked dates, accepting-bookings switch,
  next-7-days slot preview. Persisted to `users/{uid}.availability`
  and mirrored to `doctors/{uid}` (`availability`,
  `availabilitySummary`, `acceptingBookings`); `verified` untouched.
  `DoctorAvailability.slotsForDate()` generates bookable slot labels.
  NOTE: owner booking still lists sample doctors with fixed slots —
  wiring real-doctor availability into booking depends on the
  discoverability gap (audit priority 6) and is not done here.
- Rules: `consultations` / `followUps` match blocks in
  `firestore.rules` — doctor writes own, owner reads own, sample
  records rejected.

## Sample / demo mode

Same UI, on-device only (`SampleDoctorWorkspace`, SharedPreferences),
labelled SAMPLE/DEMO. Sample consultations derive from the sample
cases; sample follow-ups seed two labelled examples once. Nothing
sample is written to Firestore: `DoctorWorkspaceService` throws on
`sample: true`, and `Slice5Store` (SOAP/prescriptions/labs/
credentials/reviews of sample doctors) never mirrors sample records,
gives them a `sample-demo` owner, excludes them from the real doctor
view (`visibleOfKind`), does not re-import legacy synced sample
records, and does not count them as waiting to sync.

## Not verified

No live Firebase account was exercised: Firestore paths are
code- and rules-consistent but unrun against production, and the new
rules blocks were not emulator-tested. Push registration migrated to
FID (`register`/`onRegistered`) — see `docs/NOTIFICATIONS.md`;
end-to-end push remains unverified on device.
