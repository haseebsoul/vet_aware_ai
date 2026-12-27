# Slice C core-features audit — Phase 5 (2026-12-23)

Scope: pets/vaccines, health/triage, discovery/appointments, messaging,
adoption, catalog/cart, notifications, admin, settings. Rule: every
visible control functional or honestly labelled. No push/deploy.

## Method
- Grep for dead handlers (`onPressed: () {}`, `onTap: () {}`, null
  handlers outside busy/disabled states): none found.
- Traced each area's controls to their persistence/route and checked
  success copy against where the record actually lands (account vs
  on-device), disabled-state labelling, and silent-failure paths.

## Verified functional / honestly labelled (no change)
- Pets: add/edit/delete/favourite/share, species+vaccination chips,
  photo picker, search/filters with clear; unknown vaccination shown
  as unknown, extra vaccination records preserved on edit.
- Health/triage: 3-step check with validation-gated forward navigation,
  red-flag guidance, disclaimer; AI chat labelled "Guided triage
  fallback — live AI unavailable" when the callable is down; report
  share/draft/PDF actions persist or report failure.
- Discovery/appointments: directory doctors labelled "not yet on
  VetAware" with no booking/chat; registered verified doctors bookable;
  doctor dashboard/clinical tools locked honestly for non-doctors;
  sample clinical records flagged sample/on-device.
- Messaging: send/photo/voice/mute/typing/read receipts; failures
  surface as snackbars and mute rolls back; calling screen is an
  explicit unavailable state.
- Adoption/catalog/cart: search/category/species/sort/wishlist/favourites,
  quantity capped at 99 with remove at 1, clear-cart confirm, online
  payment radio disabled and labelled "Not available yet", cash on
  delivery only, catalog availability confirmed-on-order labelling.
- Notifications: inbox, mark read/all, categories, quiet hours, push
  labelled "not set up yet — events arrive while you use the app".
- Admin: role dropdown, doctor verification switch, collection delete
  with confirm, catalog seeding — all report failure; empty/error
  states distinct from loading.
- Settings: theme/sound/volume/mute/haptics/notification toggles all
  persist per account; export copies real JSON; delete account reports
  reauth honestly.

## Defects found and fixed
1. **False confirmation promises for on-device records.** Guest or
   cloud-failed booking/adoption-inquiry/order dialogs claimed the
   doctor/shelter/delivery would confirm, though the record never left
   the device. Copy now branches on where it saved and tells the user
   to sign in and redo it. Same for the persistent "inquiry saved" text.
2. **Support reply promise.** "We will reply in-app" — no reply inbox
   exists. Now: ticket saved to account, no in-app reply inbox yet.
3. **Vaccination due wording.** Due-date math used raw timestamps:
   due today read "in 0 days", tomorrow "in 1 days". Now date-only
   comparison with "Due today/tomorrow" wording.
4. **Quiet-hours minutes silently discarded.** Time picker allowed
   22:30 but stored/displayed 22:00. `QuietHours`/`SoundQuietHours`
   now carry minutes end-to-end (minute-aware `contains`, `HH:MM`
   labels, 5-part persisted value, legacy 3-part values still parse).
5. **Notification tap routing.** Appointment notifications opened the
   doctors list and order notifications the store. Added `/appointments`
   and `/orders` routes; taps now land on My appointments / Order history.
6. **Dead tabs in locked clinical tools.** Non-doctors saw SOAP/
   Prescriptions/Lab tabs that switched nothing. Tab bar hidden in the
   locked state.
7. **Voice-note notification body** said "Sent a photo". Now branches
   on audio vs image.
8. **Clear saved pet search (guest)** claimed "cleared" though guest
   searches are never saved. Now says so.

## Screenshots (this folder, 390×844, settled UI)
`doctors`, `doctor_detail_registered` (explicit "Dr. Test Doctor"
screenshot fixture), `doctor_detail_directory` (sourced public
directory entry), `book_appointment`, `my_appointments`,
`doctor_dashboard_locked`, `clinical_tools_locked`,
`clinical_soap_sample`, `clinical_prescriptions_sample`,
`clinical_lab_sample`, `shared_reports`, `doctor_reviews`.
Regenerate: `flutter test --update-goldens test/phase5_doctor_screenshots_test.dart`.
No Firebase doctor session exists in tests, so dashboard/clinical
capture their honest locked states and clinical tabs use sample mode;
a signed-in doctor's populated workspace is NOT verified by these shots.

## Evidence
- `flutter analyze`: No issues found.
- New `test/slice_c_phase5_test.dart` (quiet-hours minutes + legacy
  parse, vaccine due today/tomorrow): 3/3 pass.
- `test/phase5_doctor_screenshots_test.dart`: 12/12 goldens generated;
  doctors, dashboard-locked, booking, registered detail, prescriptions
  and shared-reports shots visually inspected.
- Regression: sound + design-system (26 total with new tests) and
  slice_c AI/messaging + health + navigation (20) all pass.
- Not run: full suite (concurrent slices are editing the same tree;
  doctors/admin-adjacent files changed under this audit), live Firebase
  E2E, push/deploy (excluded by task).
