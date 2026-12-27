# Catalog seeding (adoption listings + store products)

## How the app reads the catalog

Discover and Store read Firestore first
(`lib/services/catalog_repository.dart`):

1. `adoptionListings` / `products` collections, when they contain
   documents (signed-in read per `firestore.rules`).
2. Otherwise the bundled seed catalog in `lib/data/demo_catalog.dart`
   (50 adoption listings + 50 products).

UI wording is "Catalog" / "Listings" in both cases and never claims
live shelter or vendor availability: availability is confirmed after
an inquiry/order. Adoption inquiries persist to
`users/{uid}/adoptionInquiries` + `adoptionApplications`; orders
persist to `users/{uid}/orders` (cash on delivery). Ratings, review
counts, stock and compare-at prices are only shown for Firestore
products, never invented for the bundled catalog.

## Seeding Firestore (one time, admin)

The collections are admin-managed (`firestore.rules`: signed-in
read, admin write). Two supported paths:

### A. In-app admin action (no service account)

Sign in with an account whose `users/{uid}` role is `admin`, open
**Admin → Overview → "Seed catalog to Firestore"**. This batch-writes
all 100 documents by id and is safe to re-run.

### B. Script with a service account

```sh
cd functions && npm install        # provides firebase-admin
GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json \
  node ../tool/seed_catalog.js
```

`tool/seed_catalog.json` is generated from the bundled catalog:

```sh
~/workspace/.flutter-sdk/bin/dart tool/dump_seed_catalog.dart \
  > tool/seed_catalog.json
```

## Status / blocker (2026-12-21)

Remote seeding was **not** performed from the repair workspace:

- The Firebase CLI (logged in; projects list includes
  `vetaware-ai-a4`) has **no Firestore document import/write
  command** — `firebase firestore --help` offers only delete,
  bulkdelete, indexes, locations, operations, databases and backups.
- No service-account credentials are available in the workspace, and
  extracting the CLI's stored auth token is not an acceptable route.
- No admin app session was available to press the in-app seed action.

So the catalog currently ships bundled and is presented as a catalog
(see above); one admin sign-in + the seed button makes Discover and
Store read live Firestore data with no code change. After seeding,
admins can edit/delete listings and products from the Admin screen,
and real shelter/vendor entries should replace the seed entries
(`catalogSeed: true` marks the seeded documents).
