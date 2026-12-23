"use strict";

/**
 * One-time bootstrap for the first VetAware admin custom claim.
 *
 * Prerequisites:
 *   1. Install functions dependencies: npm --prefix functions install
 *   2. Set GOOGLE_APPLICATION_CREDENTIALS to a service-account JSON file
 *      stored OUTSIDE this repository (never commit or share that file).
 *   3. In Firestore, the intended user's users/{uid}.role must already
 *      be "admin". This script refuses to promote an ordinary account.
 *
 * Run:
 *   npm --prefix functions run grant-admin-claim -- --uid FIREBASE_UID --confirm
 *
 * This does not deploy Cloud Functions, change billing, or touch user data
 * beyond the role custom claims. It preserves all unrelated custom claims.
 */

const {initializeApp, applicationDefault, getApps} =
  require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore} = require("firebase-admin/firestore");

function parseArgs(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i += 1) {
    const value = argv[i];
    if (value === "--uid") args.uid = argv[++i];
    else if (value === "--confirm") args.confirm = true;
    else throw new Error(`Unknown argument: ${value}`);
  }
  return args;
}

async function main() {
  const {uid, confirm} = parseArgs(process.argv.slice(2));
  if (!uid || !/^[A-Za-z0-9:_-]{20,128}$/.test(uid)) {
    throw new Error("Provide a valid Firebase UID with --uid.");
  }
  if (confirm !== true) {
    throw new Error("No changes made. Re-run with the explicit --confirm flag.");
  }
  if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    throw new Error(
      "GOOGLE_APPLICATION_CREDENTIALS must point to a service-account JSON " +
      "file outside the repository. Do not paste or commit credentials.",
    );
  }

  const projectId = process.env.GCLOUD_PROJECT ||
    process.env.FIREBASE_PROJECT_ID || "vetaware-ai-a4";
  if (getApps().length === 0) {
    initializeApp({credential: applicationDefault(), projectId});
  }

  const auth = getAuth();
  const db = getFirestore();
  const user = await auth.getUser(uid);
  const profileRef = db.collection("users").doc(uid);
  const profile = await profileRef.get();
  if (!profile.exists || profile.get("role") !== "admin") {
    throw new Error(
      "Refusing to grant claims: users/{uid} must already exist with role=admin.",
    );
  }

  const claims = {...(user.customClaims || {}), role: "admin", admin: true};
  await auth.setCustomUserClaims(uid, claims);

  console.log(
    `Admin custom claims granted to UID ${uid} in project ${projectId}. ` +
    "The user must refresh their ID token (sign out/in or force refresh).",
  );
}

main().catch((error) => {
  console.error(`Admin claim bootstrap failed: ${error.message}`);
  process.exitCode = 1;
});
