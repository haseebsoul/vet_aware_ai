#!/usr/bin/env node
/**
 * Seed the VetAware catalog into Firestore.
 *
 * Writes tool/seed_catalog.json into the `adoptionListings` and
 * `products` collections of the Firebase project. The app reads
 * those collections first and falls back to the bundled catalog
 * until they are seeded (see docs/CATALOG_SEEDING.md).
 *
 * Requires firebase-admin credentials — there is no service account
 * in this repo, and the Firebase CLI has no Firestore document
 * import/write command, so run this with your own credentials:
 *
 *   cd functions && npm install   # provides firebase-admin
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json \
 *     node ../tool/seed_catalog.js
 *
 * Or sign in to the app as an admin and use
 * Admin -> Overview -> "Seed catalog to Firestore" (no service
 * account needed; firestore.rules allow admin writes).
 *
 * Safe to re-run: documents are overwritten by id.
 */
const fs = require('fs');
const path = require('path');

let admin;
try {
  admin = require('firebase-admin');
} catch (_) {
  try {
    admin = require(path.join(__dirname, '..', 'functions', 'node_modules', 'firebase-admin'));
  } catch (_) {
    console.error(
      'firebase-admin not found. Run `npm install` in functions/ first.',
    );
    process.exit(1);
  }
}

async function main() {
  if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    console.error(
      'GOOGLE_APPLICATION_CREDENTIALS is not set. Point it at a ' +
        'service-account JSON for the VetAware Firebase project, or ' +
        'use the in-app Admin seed action instead.',
    );
    process.exit(1);
  }
  admin.initializeApp({ credential: admin.credential.applicationDefault() });
  const db = admin.firestore();
  const seed = JSON.parse(
    fs.readFileSync(path.join(__dirname, 'seed_catalog.json'), 'utf8'),
  );

  let written = 0;
  for (const collection of ['adoptionListings', 'products']) {
    const docs = Object.entries(seed[collection] || {});
    for (let i = 0; i < docs.length; i += 400) {
      const batch = db.batch();
      for (const [id, data] of docs.slice(i, i + 400)) {
        batch.set(db.collection(collection).doc(id), data);
        written++;
      }
      await batch.commit();
    }
    console.log(`${collection}: ${docs.length} documents`);
  }
  console.log(`Done. ${written} documents written.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
