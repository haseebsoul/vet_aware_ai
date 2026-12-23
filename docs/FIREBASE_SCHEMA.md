# VetAware AI — Firebase schema, access model, retention

Status: **implemented in repo, NOT deployed.** Deploying Cloud Functions
(and creating a Storage bucket on newer projects) requires the **Blaze
plan**; this project is on Spark, so `functions/` and `storage.rules`
cannot go live until the owner upgrades and sets secrets. Firestore
rules + indexes deploy on Spark:
`firebase deploy --only firestore:rules,firestore:indexes`.

Sources of truth: `firestore.rules`, `storage.rules`,
`firestore.indexes.json`, `functions/index.js`. Field lists below were
reconciled against the Dart client (`lib/services/*`, screens) — where
the client still stores sample/demo data, that is called out honestly.

## Identity, roles, claims

| Mechanism | Values | Set by | Trusted by |
|---|---|---|---|
| `users/{uid}.role` | `owner` \| `doctor` \| `admin` \| `clinic` \| `shelter` \| `vendor` | signup (owner/doctor only); privileged roles assigned by an admin | UI routing; Firestore rules; custom claims where available |
| Custom claim `admin:true` | bool | `updateUserRole` callable / console | rules `isAdmin()`, admin callables, storage credentials |
| Custom claim `role` | owner/doctor/admin/clinic/shelter/vendor | `updateUserRole` callable | UI/server role context where available |
| Custom claim `doctorVerified` | bool, informational only | `verifyDoctor` callable | not used for authorization; Firestore `doctors/{uid}.verified` is authoritative and revocable on Spark |
| `doctors/{uid}.verified` | bool | admin only (`verifyDoctor`) | directory UI, rules fallback |
| `users/{uid}.credentialStatus` | `none` \| `pendingVerification` \| `verified` \| `rejected` | user may only set `pendingVerification`; admin sets the rest | doctor UI |
| `users/{uid}.aiConsent` | boolean, explicit opt-in required for live AI; `aiConsentUpdatedAt` timestamp | owner may update only their own consent fields; Worker and callable re-check on every request | AI request authorization |

Rules guarantee: nobody can self-verify, self-promote to admin, or set
`verified*`/`admin`/`claims` fields. **Migration TODO:** grant the
existing admin the `admin:true` claim (console or one-off Admin SDK
script), confirm, then delete the legacy `role == 'admin'` fallback in
`firestore.rules:isAdmin()`. Claim changes need a fresh ID token
(sign out/in or `getIdToken(true)`).

## Collections

### `users/{uid}` — profile (owner + admin read; list admin-only)
Fields: `displayName, email, role, clinic, specialization, fee`
(doctor mirror), `fcmTokens[]` (≤10), `fcmTokenUpdatedAt`,
`credentialFileName, credentialStatus, credentialUploadedAt`,
`aiConsent` (bool; `false` blocks `aiChat`), `createdAt, updatedAt`.
Retention: until account deletion.

Subcollections (all owner-isolated unless noted):

| Path | Fields (client) | Access | Retention |
|---|---|---|---|
| `pets/{petId}` | `name, nameLower, species, breed, breedLower, age, dateOfBirth, gender, weightKg, imagePath, imageBase64 (≤770k chars), isVaccinated, vaccinationStatus, vaccinationRecords[] (≤50), notes, isFavourite, ownerId, ownerUid, schemaVersion, createdAt, updatedAt` (ISO strings) | owner CRUD | account life |
| `orders/{orderId}` | `id, items[{productId,name,qty,pricePkr,isSample}], subtotalPkr, deliveryPkr, totalPkr, paymentMethod, isSandbox=true, status='sandbox-placed', customerName, phone, address, city, createdAtIso, createdAt`, server adds `serverValidation{status,problems,server*Pkr,validatedAt}` | owner create/read; admin read/update/delete; **no client update**; collection-group admin read | keep for support/audit; purge on account deletion |
| `adoptionInquiries/{petId}` | `petId, petName, species, isSample, status (demo-inquiry\|submitted\|withdrawn), createdAt` | owner CRUD | account life |
| `aiConversations/{id}` | `title, petId, petName, guidedTriage, messages[] (≤100), updatedAt` (ISO) | owner CRUD | account life; user-deletable |
| `supportTickets/{id}` | `message, status='open', createdAt`; admin may add reply/status | owner create/read/delete; admin read/update; CG admin read | 1 year after closure (manual/job) |
| `notifications/{id}` | `kind, title, body, read, dedupeKey, senderUid, createdAt`, server adds `pushClaimed, expireAt` | recipient read/delete; client may create only in own inbox; cross-user creation is trusted-backend-only (not deployed on Spark) | **TTL 90 days** via `expireAt` |
| `slice5Records/{id}` | `{id, kind, ownerUid, createdAtIso, updatedAtIso, synced, …}`; kinds: medication, redeemedShare, emergencyProfile, soapNote, prescription, labRequest, credential, roleItem; `imageBase64 ≤770k` | owner CRUD | account life |
| `payments/{id}` | server-written only (future gateway) | owner/admin read; **client write denied** | financial retention per provider/law |

### Top-level

| Path | Fields | Access | Retention |
|---|---|---|---|
| `appointments/{id}` | `id, ownerUid, doctorId (uid or sample id), doctorName, clinic, isSampleDoctor, dateIso (YYYY-MM-DD), slot, petId, petName, petSpecies, reason, status (requested\|confirmed\|completed\|cancelled), createdAtIso, createdAt` | owner + addressed doctor + admin read; owner create; **status-only** role-scoped transitions; owner/admin delete | account life; anonymise after 2 years (future job) |
| `doctors/{uid}` | `name, clinic, specialization, fee, city, bio, photoBase64 (doctor's own uploaded photo, compressed base64 ≤245760 chars — zero-paid, no Storage), photoUpdatedAt, verified, verifiedAt, verifiedBy` — no email/phone/credentials allowed | signed-in read; self create/update (never `verified*`/ratings); admin verify | until doctor deletes account |
| `conversations/{uidA_uidB}` | `participants[2], participantNames{}, lastMessage, lastMessageAt, lastSenderId, unreadCounts{}, typing{}, mutedBy[], createdAt` | participants only; membership immutable | account life |
| `conversations/{id}/messages/{id}` | `senderId, text (≤4000), imageBase64?, audioBase64?, audioDurationMs?, createdAt, readBy[]` | participants; create as self, `readBy=[self]`; update readBy only; no delete | account life |
| `messages/{id}` (legacy) | `participants[2], senderUid, text, createdAt, createdAtIso` | participants read/create; immutable | migrate to conversations, then delete collection |
| `sharedReports/{id}` | `ownerUid, ownerName, doctorUid, doctorName, petName, title, reportText (≤50k), pdfBase64 (≤900k), consentGiven, status (draft\|sent\|viewed\|accepted\|inReview\|completed\|closed), statusHistory[] (≤50), createdAt, updatedAt` | owner full; **verified** addressed doctor read + status-only update; consent required to send | account life; owner-deletable |
| `petShares/{code}` | `code (6 chars, = doc id), kind=familyShare, ownerUid, ownerName, access, petName + pet snapshot, expiresAtIso (+7d), revoked, createdAtIso, updatedAtIso, synced` | `get` by exact code (not revoked) or owner; `list` owner-only (no enumeration); owner write | expires 7 days; owner deletes/revokes |
| `lostFoundPosts/{id}` | `kind, ownerUid, postType (lost\|found), petName, species, area, contact, description, status (open\|reunited\|closed), posterName, createdAtIso, updatedAtIso, synced` | signed-in read; poster write; admin moderate | close/delete when reunited; purge stale >1 year (future job) |
| `appointmentReviews/{id}` | `kind, ownerUid, appointmentId, doctorId, doctorName, isSampleDoctor, stars 1–5, comment, reviewerName, createdAtIso, updatedAtIso, synced` | signed-in read; reviewer write | account life |
| `adoptionListings/{id}` | admin-managed catalogue (`petName/name, species, status, ownerUid/shelterUid, createdAt, …`) — client currently shows labelled samples | signed-in read; admin write | while listed |
| `products/{id}` | admin-managed (`name, category, pricePkr, …`) — client currently sample catalogue | signed-in read; admin write | while listed |
| `adoptionApplications/{id}` | `applicantUid, listingId, listingOwnerUid, petName, message, status (submitted\|underReview\|approved\|rejected\|withdrawn), createdAt, updatedAt` | applicant + listing owner + admin; status-only transitions | 1 year after decision |
| `organizationWorkspaces/{uid}` | `ownerUid, role (clinic\|shelter\|vendor), createdAt, updatedAt`; subcollection `records/{id}`: `ownerUid, role, category, title, detail, status, createdAt, updatedAt` | only the matching role account may manage its own workspace; admin may inspect | account life; owner/admin delete policy |
| `payments/{id}` | server-written (`ownerUid, orderId, amountPkr, status, gatewayRef, …`) | owner/admin read; **client write denied** | financial retention |
| `auditLogs/{id}` | `action, actorUid, targetUid, metadata{}, createdAt, expireAt` — metadata only, never content | admin read; **client write denied** | **TTL 2 years** via `expireAt` |
| `_rateLimits/{id}` | `uid, minuteStart/Count, dayStart/Count, expireAt` | **no client access** | **TTL ~2 days** via `expireAt` |

Everything else: default deny.

## Storage paths (`storage.rules`, not yet used by client)

Client images are base64 in Firestore today (capped in rules). Target:

| Path | Read | Write | Limits |
|---|---|---|---|
| `users/{uid}/profile/{file}` | owner | owner | image ≤5 MB |
| `users/{uid}/pets/{petId}/{file}` | owner | owner | image ≤10 MB |
| `users/{uid}/medical/**` | **owner only** | owner | pdf/image ≤20 MB |
| `users/{uid}/credentials/{file}` | owner + admin claim | owner | pdf/image ≤10 MB |
| `conversations/{cid}/{uid}/{file}` | participants (Firestore check) | participant, own subpath | image/audio ≤10 MB |
| `public/doctors/{uid}/{file}` | signed-in | owner | image ≤5 MB |
| `public/listings|products/{file}` | signed-in | admin | image ≤10 MB |

Doctor access to medical files is never direct bucket access: mint a
short-lived signed URL from a function after consent + verified check
(not implemented; `sharedReports` carries the PDF today).
Retention mirrors Firestore; `deleteUserAccount` purges `users/{uid}/`.

## Indexes (`firestore.indexes.json`)

Single-field queries used today (ownerUid/doctorId equality,
participants array-contains, orderBy updatedAt/createdAt in
subcollections) need no composite index. Composites declared for the
sorted/filtered variants and admin collection-group views:
appointments (owner/doctor × status × dateIso), conversations
(participants + lastMessageAt), legacy messages (participants +
createdAt), sharedReports (owner/doctor × status × updatedAt), doctors
(verified + specialization + name), adoptionListings (status +
createdAt), adoptionApplications (listingOwner/applicant + status +
createdAt), products (category + pricePkr), lostFoundPosts
(postType/status + createdAtIso), appointmentReviews (doctorId +
createdAtIso), users (role + displayName), orders + supportTickets
collection-group (status + createdAt), auditLogs (action/targetUid +
createdAt). Field overrides enable collection-group `createdAt` and
TTL on `notifications/auditLogs/_rateLimits.expireAt`.

## Cloud Functions (`functions/index.js`, v2)

| Export | Type | Behaviour |
|---|---|---|
| `aiChat` | callable, secret `GEMINI_API_KEY` | auth + `consent:true` + profile `aiConsent` gate; 1–20 msgs, ≤4k chars each; rate limit 10/min, 200/day (`_rateLimits`); Gemini `generateContent` (`GEMINI_MODEL`, default `gemini-2.0-flash`), vet-safety system prompt; **no secret → `unimplemented` (501) `{code:'unconfigured'}`**; audit metadata only. No key in client, ever. |
| `onAppointmentCreated/Updated` | Firestore triggers | notify owner (+ real doctor), status-change notices, audit; deterministic ids |
| `onMessageCreated` | trigger `conversations/{id}/messages/{id}` | notify other participant as `msg_<messageId>` (same id as client → dedupe) + FCM |
| `onLegacyMessageCreated` | trigger `messages/{id}` | same for legacy collection |
| `onOrderCreated` | trigger `users/{uid}/orders/{id}` | recompute subtotal/delivery (Rs 250, free ≥ Rs 5,000 — mirrors cart) / total; cross-check `products.pricePkr` when present; writes `serverValidation`, flips invalid orders to `validation-failed`; notify + audit |
| `onAdoptionApplicationCreated` | trigger `adoptionApplications/{id}` | notify applicant + listing owner, audit |
| `onAdoptionInquiryCreated` | trigger `users/{uid}/adoptionInquiries/{id}` | same for the current client schema |
| `verifyDoctor` | callable, **admin claim** | sets `doctors.verified/verifiedAt/By`, `users.credentialStatus`, informational `doctorVerified` claim; Firestore doctor record controls authorization; notify + audit |
| `updateUserRole` | callable, **admin claim** | sets `users.role` + `role`/`admin` claims; self-change blocked |
| `deleteUserAccount` | callable, **admin claim** | audit first; cascade-delete user tree, appointments, reports, conversations, legacy messages, shares, posts, reviews, applications, doctor doc, Storage prefix, then Auth user |

Notifications: server writes the in-app center doc and sends FCM to
`users/{uid}.fcmTokens`, pruning dead tokens; `pushClaimed` makes
client+server duplicate writes safe.

## BLOCKED / owner actions

1. **Blaze plan** required to deploy functions (and likely to create
   the Storage bucket). Until then triggers/callables/aiChat do not
   run; the app must keep labelling AI as guided triage / unconfigured.
2. `firebase functions:secrets:set GEMINI_API_KEY` (owner's key) —
   never commit it, never ship it in Flutter.
3. Grant first admin the `admin:true` claim, then remove the legacy
   role fallback in rules.
4. After functions deploy: deny client `notifications` create in rules
   (server-only) to close the residual notification-spam surface.
5. Verify existing doctors before deploying rules, or their
   `sharedReports` access stops until `verified=true`.
6. Real payments remain unimplemented by design: orders are sandbox;
   a gateway + server-written `payments/**` is future work.
