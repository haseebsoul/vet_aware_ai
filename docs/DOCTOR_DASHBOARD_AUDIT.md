# Doctor Dashboard Audit

- **Date:** 2026-12-21
- **Branch audited:** `repair/complete-fix`
- **Scope:** `lib/screens/doctor_dashboard_screen.dart` (1,044 lines) plus related
  code: `lib/screens/slice5_clinical.dart` (Clinical tab, credentials),
  `lib/services/slice5_store.dart` (clinical persistence),
  `lib/screens/booking_screen.dart` (`AppointmentCard`, booking creation),
  `lib/screens/slice5_screens.dart` (`S5Loader`, `PetNameField`, reviews),
  `lib/screens/profile_screen.dart` (global settings), `firestore.rules`.
- **Method:** static code audit only. No live Firebase account was exercised, so
  "real UID query" below means the query/write path exists in code and is
  consistent with `firestore.rules`, not that it was run against production.

## Verdict scale

- **PASS** — section present, backed by the signed-in doctor's real UID-scoped
  data (sample data only in a clearly labelled preview mode), with an empty
  state and its core actions working in code.
- **PARTIAL** — section present but incomplete: a proxy for the real thing,
  missing core actions/linking, or data scoping/labeling caveats.
- **FAIL** — no dedicated section/workflow exists.

## How the dashboard is structured

Six bottom-navigation tabs: **Dashboard, Cases, Schedule, Clinical, Messages,
Profile** (`doctor_dashboard_screen.dart`, `NavigationBar` destinations).
Clinical has three sub-tabs: **SOAP notes / Prescriptions / Lab requests**
(`DoctorClinicalTab` in `slice5_clinical.dart`).

### Real vs sample mode (applies to every section)

- On entry the screen reads `users/{uid}` and treats the user as a real doctor
  only when `role == 'doctor'`. A read failure or any other role falls back to
  sample mode — it never shows another doctor's data.
- **Real mode:** appointments stream from Firestore
  `appointments where doctorId == uid`; status changes update that document.
  Messages stream from `messages where participants arrayContains uid`.
  Clinical records are local-first and mirrored to
  `users/{uid}/slice5Records/{id}` (pulled back on Clinical-tab entry via
  `S5Loader`). Profile saves merge into `users/{uid}` and mirror to the public
  directory doc `doctors/{uid}`. `firestore.rules` matches: appointments are
  readable/updatable only by owner/assigned doctor (or admin), messages only by
  participants, `slice5Records` owner-only, and a doctor cannot self-set
  `verified` on `doctors/{uid}`.
- **Sample mode (non-doctor / signed out):** a persistent `SAMPLE MODE` banner
  names the sample profile being previewed. Cases are 4 generated sample cases
  (Milo/Luna/Coco/Bruno, `isSample: true`) plus on-device demo bookings for that
  sample doctor from `LocalStore`; status changes persist on-device only
  (`slice_b_sample_case_status`). The Profile tab becomes a sample-doctor
  picker. Sample message replies stay on-device.
- **Demo mode (real doctor, opt-in toggle on Dashboard, persisted as
  `slice5_doctor_demo_mode`):** swaps the real queue for the same labelled
  sample patients under a `DEMO MODE` banner; sample and real cases are never
  merged into one list. This is the intended preview path for a new doctor
  account with zero real appointments.

### Known scoping caveats (affect Clinical sections)

1. `Slice5Store.ofKind()` filters by record `kind` only — not by `ownerUid`
   and not by the `sample` flag. The on-device cache
   (`slice5_records_v1` in SharedPreferences) is not partitioned per account,
   so SOAP/prescription/lab/credential records created in sample/demo mode, or
   by a different account on the same device, remain visible (sample ones are
   badged `SAMPLE`) after switching to a real doctor account. The Firestore
   copy is correctly UID-scoped; the local cache is not.
2. The sample-mode banner says clinical records "are saved on this device only",
   but `s5Save()` → `Slice5Store.save()` mirrors to
   `users/{uid}/slice5Records` whenever *any* user is signed in — including a
   non-doctor in sample mode or a doctor in demo mode. The record is flagged
   `sample: true`, but it does leave the device, contrary to the banner text.
   (The credential card additionally guards its `users/{uid}` metadata mirror
   with `!sampleMode`, but the slice5 record itself still syncs.)
3. Clinical records identify the patient by free-text `patientName` (+ species)
   only. They are not linked to an appointment ID, owner UID, or pet ID, and
   `PetNameField` suggests the *signed-in user's own* pets — for a doctor that
   is the doctor's pets, not the patient's. There is no patient picker drawn
   from the doctor's cases.

## Section-by-section results

| # | Section | Verdict | Evidence |
|---|---------|---------|----------|
| 1 | Overview | **PASS** | Dashboard tab: greeting, Today/Requested/Confirmed/Completed stat cards (tappable, jump to Schedule/Cases), "Case mix" bar chart, reviews summary card linking to `ReviewsScreen`, "Next up" (first 3 cases with actions), demo-mode toggle for real doctors. Counts derive from the same UID-scoped case list. Empty state: "No appointments yet" with a "Complete profile & credentials" action. Caveat: the reviews card only listens to `Slice5Store.version` and does not itself trigger a remote pull, so on a cold entry it can show "No reviews yet" until another screen loads the store. |
| 2 | Patients | **PARTIAL** | No dedicated patients list, search, or patient detail/history. The Cases tab is the proxy: appointment cards showing pet name/species, date/slot, reason and status. No owner name/contact, no per-patient timeline, no filtering by status or patient. Empty state present ("No cases yet", action opens Clinical). |
| 3 | Appointments | **PASS** | Real stream `appointments where doctorId == uid`, sorted by date; Confirm/Decline on `requested`, Complete on `confirmed`, written back to Firestore in real mode and persisted on-device in sample/demo mode; error snackbar if the cloud update fails; cloud-load error surfaces as a banner. Empty states on Dashboard, Cases and Schedule. Limits: no reschedule, no cancel of a confirmed appointment, no appointment detail view. |
| 4 | Calendar | **PARTIAL** | Schedule tab groups the same cases by day (`dateIso` headings, sorted) with the same actions — a day-grouped list, not a calendar: no month/week grid, no today highlighting, no free/busy or slot view. Empty state present ("Nothing scheduled"). |
| 5 | Consultations | **FAIL** | No consultation workflow: nothing to start/join/complete a consult (in-person or telehealth) from a confirmed appointment, and no consult state on the appointment. Proxies only: Messages for chat and SOAP notes for documentation, neither linked to the appointment. (The only "consultation" in the codebase is the owner-facing health-check wording in `check_screen.dart`.) |
| 6 | Messages | **PARTIAL** | Real mode streams `messages where participants arrayContains uid`, renders bubbles (You / Pet owner), and replies write a new `messages` doc to the other participant; sample mode is a labelled on-device thread. Empty states for both no-messages and load-error. Limits: all conversations are flattened into one chronological list — no thread list or thread selection; the reply target is silently "the most recent other participant", so with two owners the doctor cannot choose who to reply to; senders are unnamed; and the empty state has no composer, so a doctor cannot initiate a message. Note `firestore.rules` flags this top-level `messages` collection as legacy next to the primary `conversations/{id}/messages` schema used by the owner Messages screen — the two do not interoperate. |
| 7 | Records (medical records) | **PARTIAL** | Clinical tab holds SOAP notes, prescriptions and lab requests with sync chips (Synced / On device), copy-to-share and delete. But there is no unified patient medical record: records are three separate kind-filtered lists keyed by free-text patient name, unlinked to appointments/owners/pets (see caveats 1–3). No attachments or visit history. Empty state per sub-tab. |
| 8 | SOAP notes | **PARTIAL** | Create with S/O/A/P fields; completeness logic auto-marks `final` vs `draft`; list shows sections, sample badge and sync chip; copy and delete. Empty state present. Limits: no edit after creation; patient is free text; subject to caveats 1–2 (local cache not UID/sample filtered; sample notes sync to the signed-in user's cloud records despite the banner). |
| 9 | Prescriptions | **PARTIAL** | Create with multiple validated medicine items (drug/dose/frequency/days), owner notes, rendered prescription text, "Copy to share", delete. Empty state present. Limits: sharing is clipboard-only — not sent to the owner or attached to the appointment; no edit; same caveats 1–2. |
| 10 | Lab requests | **PARTIAL** | Create from a fixed test catalogue (CBC, chemistry, urinalysis, faecal, skin scraping/cytology, X-ray, ultrasound, culture & sensitivity) with routine/urgent priority and clinical notes; status advances requested → … → reviewed; free-text result entry; delete. Empty state present. Limits: no external lab integration, result is plain text (no report attachment/values), not linked to appointment/patient record; same caveats 1–2. |
| 11 | Follow-ups | **FAIL** | No follow-up concept anywhere in the doctor workspace (no matches for follow-up/followUp in `lib/`): completing an appointment does not prompt or schedule a follow-up, and there is no follow-up list, reminder, or due-date tracking. |
| 12 | Availability | **FAIL** | A doctor cannot set working hours, days, slot length, or blocked dates: the profile form has only display name, clinic, specialisation and fee. The only availability in the app is static display text on the 5 sample doctors (`lib/data/doctors.dart`, e.g. "Mon–Sat · 10 AM – 6 PM"), and booking offers fixed slots regardless of the doctor. |
| 13 | Profile | **PARTIAL** | Real mode: editable form (display name, clinic, specialisation, fee) saving to `users/{uid}` and mirroring to `doctors/{uid}` without touching admin-controlled `verified`; credential image upload (size-capped base64 thumbnail, `pendingVerification`, metadata mirrored to `users/{uid}`) with status shown; sample mode: labelled sample-doctor picker + sample credential card. Limits: no photo, bio, languages, or availability fields; the saved directory entry is not what the Doctors screen lists (that screen still shows the sample catalogue), so a real doctor's profile does not yet make them discoverable/bookable by owners. |
| 14 | Settings | **PARTIAL** | No settings inside the doctor dashboard itself (only the demo-mode toggle on Dashboard). Global settings exist outside it on the owner Profile screen — theme, sound & haptics, notifications/quiet hours, care reminders, support, export, delete account — reachable by leaving the dashboard. No doctor-specific settings (e.g. appointment notifications, consultation preferences). |

**Tally: 2 PASS (Overview, Appointments), 9 PARTIAL, 3 FAIL
(Consultations, Follow-ups, Availability).**

## Empty states inventory

Present and specific (icon + title + guidance, several with an action):
Dashboard "No appointments yet" (→ Profile), Cases "No cases yet"
(→ Clinical), Schedule "Nothing scheduled", Messages "No messages yet" /
"Messages unavailable", SOAP "No SOAP notes yet", Prescriptions
"No prescriptions yet", Lab "No lab requests yet". Role-check loading shows a
skeleton list. Missing: a patients empty state (no patients section), and the
Messages empty state offers no way to start a conversation.

## Screenshots

`docs/ui-review/after/` exists and contains **18 PNG screenshots**, all
390×844: `admin.png`, `cart.png`, `discover.png`, `doctor_dashboard.png`,
`doctors.png`, `health.png`, `home.png`, `landing.png`, `login.png`,
`messages.png`, `my_pets.png`, `notification_settings.png`,
`notifications.png`, `profile.png`, `signup.png`, `sound.png`, `store.png`,
`theme.png`. Only one (`doctor_dashboard.png`) covers the doctor workspace —
there are no captures of the Cases/Schedule/Clinical/Messages/Profile tabs.

## Priority gaps

1. **Availability (FAIL)** — without doctor-set hours/slots, real doctors
   cannot control when owners book; booking slots are fixed.
2. **Follow-ups (FAIL)** and **Consultations (FAIL)** — the post-visit and
   during-visit workflows are absent; completing a case is a dead end.
3. **Clinical data scoping (caveats 1–2)** — partition/filter the local
   Slice5 cache by `ownerUid` and `sample`, and stop sample/demo clinical
   records syncing to the cloud (or correct the banner). This is the only
   finding where sample data can leak into a real workspace view.
4. **Linkage** — attach SOAP/prescriptions/labs (and messages) to
   appointment/patient/owner IDs so Records becomes a per-patient history and
   prescriptions can be sent to the owner instead of copied.
5. **Messages threading** — per-owner threads with names and a chosen reply
   target; migrate to the primary `conversations` schema so doctor and owner
   messaging interoperate.
6. **Discoverability** — surface verified real doctors from `doctors/{uid}`
   in the Doctors screen so profile completion leads to bookings.
