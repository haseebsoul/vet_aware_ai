# VetAware AI — Teacher Demo Instructions

Live app: https://vetaware-ai-a4.web.app
Firebase project: `vetaware-ai-a4` · Branch: `repair/complete-fix`

## Before the demo

1. Open the live link in a browser (hard-refresh once if an old build loads).
2. Use two accounts you control: one pet-owner account and one doctor
   account. Register them in the app if needed (Sign up → choose role).
3. **Doctor verification is admin-only by design.** A newly registered
   doctor is *unverified* and cannot be booked — this is intentional
   (no automatic verification on registration). To demo booking, an
   admin must first set `verified: true` on the doctor's
   `doctors/{uid}` document in the Firebase console
   (Firestore → `doctors` → doctor's uid → `verified` = `true`).
   Without that step, the Doctors screen honestly shows
   "No verified doctors yet" and booking is unavailable — do not
   present unverified/directory doctors as bookable.

## Demo script (owner flow)

1. **Sign up / log in** as the owner. Show the Home screen.
2. **My Pets** → add a pet (name, species, details). It persists in
   Firestore under your account; refresh the page to prove it.
3. **Health** → open health tools for the pet; records are stored
   per-account (local data is isolated per signed-in user).
4. **Doctors** → show the verified doctor (after admin verification
   above) and the public directory profiles, which are clearly
   labelled as not yet on VetAware and are not bookable.
5. **Book an appointment** with the verified doctor: pick date/slot,
   pet and reason, submit. The request is written to Firestore
   `appointments`, addressed to the doctor's uid. Rules reject
   bookings to missing/unverified doctors and self-booking.
6. **Messages** → message the doctor; messages persist and are
   visible to both accounts only.
7. **AI chat** → ask a pet-care question. Live AI runs through the
   authenticated server callable `aiChat` (no provider key in the
   client). If the server secret/Blaze is not configured, the app
   honestly falls back to clearly-labelled rule-based guided triage —
   say so; it is not a diagnosis or prescription.
8. **Discover / Store** → browse adoption listings and products;
   inquiries/orders persist. Online payment is not live — cash on
   delivery only; do not claim otherwise.

## Demo script (doctor flow)

1. Log out, log in as the verified doctor account.
2. **Dashboard** shows the doctor workspace (non-doctors get a locked
   screen). The pending appointment from the owner flow appears.
3. **Confirm** the appointment (status transitions are rule-enforced:
   owner cancels; doctor confirms/completes/cancels; booking fields
   cannot be rewritten).
4. **Messages** → reply to the owner; switch back to the owner
   account to show the reply and the confirmed status.

## Honest limits to state if asked

- Doctor verification requires the admin step above; unverified
  doctors are listed as registered-only and cannot be booked.
- Live AI depends on the server callable being deployed with its
  secret (Blaze plan); otherwise guided triage only.
- Payments are cash-on-delivery; no online payment or in-app calling.
- Catalog (store/adoption) is bundled until an admin seeds it to
  Firestore; availability is confirmed after inquiry/order.
- No APK/AAB is provided; the demo is the live web build.

## Verification evidence (this build)

- `flutter analyze` — no issues.
- `flutter test` — full suite passing (see commit message / report).
- `flutter build web --release` — succeeded; deployed to Firebase
  Hosting with Firestore rules + indexes.
