// Slice B: Firestore security-rules emulator tests — appointment
// security + 1-1 messaging participants-only, plus synthetic
// owner/doctor/admin end-to-end workflows (registration profile,
// admin verification, verified-only booking, accept/reject/cancel,
// messaging both ways + read receipts, logout/account-switch
// isolation, persistence across re-sign-in).
//
// Run:  npm install && npm test
//   (firebase emulators:exec --only firestore,auth --project demo-vetaware)
// The emulator loads the real ../../firestore.rules via firebase.json.
// Auth users are created in the Auth emulator; fixtures are seeded with
// the emulator admin token (Bearer owner, rules bypass, emulator-only).
// All doctors/owners are synthetic emulator fixtures — production is
// untouched and no real vet is verified by these tests.
//
// Why REST instead of @firebase/rules-unit-testing: in this VM the JS
// SDK transport to the emulator fails (RST_STREAM protocol error /
// client-offline, Node 24) and the rules-unit-testing rules-load PUT
// returns 500/404 from the emulator, even with trivial rules. REST
// against the same emulator exercises the identical compiled rules.
const FS = "http://127.0.0.1:8080/v1/projects/demo-vetaware/databases/(default)/documents";
const AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1";

let pass = 0, fail = 0;
function check(name, got, want) {
  const ok = got === want;
  ok ? pass++ : fail++;
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}: HTTP ${got} (want ${want})`);
}

async function call(method, url, token, body) {
  const r = await fetch(url, {
    method,
    headers: { "Content-Type": "application/json",
               ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  return r.status;
}
const sv = (v) =>
  typeof v === "string" ? { stringValue: v } :
  typeof v === "boolean" ? { booleanValue: v } :
  typeof v === "number" ? { integerValue: String(v) } :
  v === null ? { nullValue: null } :
  Array.isArray(v) ? { arrayValue: { values: v.map(sv) } } :
  { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, sv(x)])) } };
const docBody = (obj) => ({ fields: Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, sv(v)])) });
const create = (path, token, obj) =>
  call("PATCH", `${FS}/${path}?currentDocument.exists=false`, token, docBody(obj));
const get = (path, token) => call("GET", `${FS}/${path}`, token);
const update = (path, token, obj) => {
  const mask = Object.keys(obj).map((k) => `updateMask.fieldPaths=${k}`).join("&");
  return call("PATCH", `${FS}/${path}?${mask}`, token, docBody(obj));
};
const del = (path, token) => call("DELETE", `${FS}/${path}`, token);

// Value assertions (persistence checks), same pass/fail accounting.
function checkVal(name, got, want) {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  ok ? pass++ : fail++;
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}: ${JSON.stringify(got)} (want ${JSON.stringify(want)})`);
}
async function getJson(path, token) {
  const r = await fetch(`${FS}/${path}`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {},
  });
  const b = await r.json().catch(() => ({}));
  return { status: r.status, fields: b.fields ?? {} };
}
const strField = (fields, k) => fields[k]?.stringValue;
const boolField = (fields, k) => fields[k]?.booleanValue;
const arrField = (fields, k) =>
  (fields[k]?.arrayValue?.values ?? []).map((v) => v.stringValue);
// Collection list (admin user list) / filtered query (own appointments).
const listStatus = (collection, token) =>
  call("GET", `${FS}/${collection}?pageSize=5`, token);
async function queryEq(collection, field, value, token) {
  const r = await fetch(`${FS}:runQuery`, {
    method: "POST",
    headers: { "Content-Type": "application/json",
               ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify({ structuredQuery: {
      from: [{ collectionId: collection }],
      where: { fieldFilter: { field: { fieldPath: field },
               op: "EQUAL", value: { stringValue: value } } },
    } }),
  });
  const b = await r.json().catch(() => []);
  const ids = Array.isArray(b)
    ? b.filter((x) => x.document).map((x) => x.document.name.split("/").pop())
    : [];
  return { status: r.status, ids };
}

async function signUp(name) {
  const r = await fetch(`${AUTH}/accounts:signUp?key=fake-api-key`, {
    method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email: `${name}@example.com`, password: "Synthetic-1!", returnSecureToken: true }),
  });
  const b = await r.json();
  if (r.status !== 200) throw new Error(`signUp ${name}: ${r.status} ${JSON.stringify(b)}`);
  return { uid: b.localId, token: b.idToken, refreshToken: b.refreshToken, name };
}

// Raw sign-up status (duplicate-registration check).
const signUpStatus = (name) => fetch(`${AUTH}/accounts:signUp?key=fake-api-key`, {
  method: "POST", headers: { "Content-Type": "application/json" },
  body: JSON.stringify({ email: `${name}@example.com`, password: "Synthetic-1!", returnSecureToken: true }),
}).then((r) => r.status);

// Sign-in (account switch / persistence). REST has no server-side
// sign-out: the client discards its token, modelled below by making
// unauthenticated requests, then signing in as the next account.
async function signIn(name, password = "Synthetic-1!") {
  const r = await fetch(`${AUTH}/accounts:signInWithPassword?key=fake-api-key`, {
    method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email: `${name}@example.com`, password, returnSecureToken: true }),
  });
  const b = await r.json().catch(() => ({}));
  return { status: r.status, uid: b.localId, token: b.idToken, refreshToken: b.refreshToken };
}
// Session persistence: exchange the refresh token for a fresh ID token
// (what the SDK does silently across an app restart).
async function refreshSession(refreshToken) {
  const r = await fetch(
    "http://127.0.0.1:9099/securetoken.googleapis.com/v1/token?key=fake-api-key", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: `grant_type=refresh_token&refresh_token=${encodeURIComponent(refreshToken)}`,
    });
  const b = await r.json().catch(() => ({}));
  return { status: r.status, token: b.id_token };
}

const owner = await signUp("slice-b-owner");
const docOk = await signUp("slice-b-doc-verified");
const docNo = await signUp("slice-b-doc-unverified");
const docRole = await signUp("slice-b-doc-wrong-role");
const third = await signUp("slice-b-third");

// Seed fixtures bypassing rules (emulator admin token).
const seed = async (path, obj) => {
  const s = await call("PATCH", `${FS}/${path}`, "owner", docBody(obj));
  if (s !== 200) throw new Error(`seed ${path}: HTTP ${s}`);
};
await seed(`users/${owner.uid}`, { role: "owner", verified: false });
await seed(`users/${docOk.uid}`, { role: "doctor", verified: true });
await seed(`doctors/${docOk.uid}`, { name: "Synthetic Verified", verified: true });
await seed(`users/${docNo.uid}`, { role: "doctor", verified: false, credentialStatus: "pendingVerification" });
await seed(`doctors/${docNo.uid}`, { name: "Synthetic Unverified", verified: false });
await seed(`users/${docRole.uid}`, { role: "owner", verified: true }); // verified flag, non-doctor role
await seed(`doctors/${docRole.uid}`, { name: "Synthetic Wrong Role", verified: true });
await seed(`users/${third.uid}`, { role: "owner", verified: false });

const appt = (ownerUid, doctorId, extra = {}) => ({
  ownerUid, doctorId, doctorName: "Synthetic", clinic: "Synthetic",
  isSampleDoctor: false, dateIso: "2027-01-15", slot: "10:00",
  petName: "SyntheticPet", petSpecies: "Dog", reason: "rules test",
  status: "requested", createdAtIso: "2026-12-23T00:00:00Z", ...extra,
});

// --- appointment create ---
check("missing doctor denied", await create("appointments/a-missing", owner.token, appt(owner.uid, "no-such-doctor")), 403);
check("unverified doctor denied", await create("appointments/a-unverified", owner.token, appt(owner.uid, docNo.uid)), 403);
check("verified flag but non-doctor role denied", await create("appointments/a-role", owner.token, appt(owner.uid, docRole.uid)), 403);
check("verified synthetic doctor allowed", await create("appointments/a-ok", owner.token, appt(owner.uid, docOk.uid)), 200);
check("self-booking denied (verified doctor books self)", await create("appointments/a-self", docOk.token, appt(docOk.uid, docOk.uid)), 403);
check("booking for someone else (ownerUid != caller) denied", await create("appointments/a-forge", owner.token, appt(third.uid, docOk.uid)), 403);
check("unauthenticated create denied", await create("appointments/a-anon", null, appt(owner.uid, docOk.uid)), 403);
check("born-confirmed status denied", await create("appointments/a-status", owner.token, appt(owner.uid, docOk.uid, { status: "confirmed" })), 403);

// --- appointment read ---
check("owner reads own appointment", await get("appointments/a-ok", owner.token), 200);
check("addressed doctor reads appointment", await get("appointments/a-ok", docOk.token), 200);
check("third party read denied", await get("appointments/a-ok", third.token), 403);
check("unauthenticated read denied", await get("appointments/a-ok", null), 403);

// --- protected-field / transition updates ---
check("owner changes protected reason denied", await update("appointments/a-ok", owner.token, { status: "cancelled", reason: "tampered" }), 403);
check("owner reassigns doctorId denied", await update("appointments/a-ok", owner.token, { status: "cancelled", doctorId: docNo.uid }), 403);
check("owner changes protected dateIso denied", await update("appointments/a-ok", owner.token, { status: "cancelled", dateIso: "2027-02-01" }), 403);
check("doctor changes protected petName denied", await update("appointments/a-ok", docOk.token, { status: "confirmed", petName: "Tampered" }), 403);
check("owner requested->completed denied", await update("appointments/a-ok", owner.token, { status: "completed" }), 403);
check("third party update denied", await update("appointments/a-ok", third.token, { status: "cancelled" }), 403);
check("doctor confirms (status-only) allowed", await update("appointments/a-ok", docOk.token, { status: "confirmed" }), 200);
check("owner cancels confirmed (status-only) allowed", await update("appointments/a-ok", owner.token, { status: "cancelled" }), 200);

// --- self-verification guard ---
check("unverified doctor self-verifies users doc denied", await update(`users/${docNo.uid}`, docNo.token, { verified: true }), 403);
check("unverified doctor self-verifies doctors doc denied", await update(`doctors/${docNo.uid}`, docNo.token, { verified: true }), 403);

// --- messaging participants only ---
const parts = [owner.uid, docOk.uid].sort();
const cid = parts.join("_");
check("owner creates conversation with doctor", await create(`conversations/${cid}`, owner.token, {
  participants: parts,
  participantNames: { [owner.uid]: "Synthetic Owner", [docOk.uid]: "Synthetic Doctor" },
  lastMessage: "", lastSenderId: null,
  unreadCounts: { [owner.uid]: 0, [docOk.uid]: 0 }, mutedBy: [],
}), 200);
check("create conversation not including self denied",
  await create("conversations/x_y", third.token, { participants: parts, lastMessage: "" }), 403);
check("owner sends message",
  await create(`conversations/${cid}/messages/m1`, owner.token, { senderId: owner.uid, text: "synthetic hello", readBy: [owner.uid] }), 200);
check("doctor reads message", await get(`conversations/${cid}/messages/m1`, docOk.token), 200);
check("doctor replies",
  await create(`conversations/${cid}/messages/m2`, docOk.token, { senderId: docOk.uid, text: "synthetic reply", readBy: [docOk.uid] }), 200);
check("owner reads reply", await get(`conversations/${cid}/messages/m2`, owner.token), 200);
check("third party reads conversation denied", await get(`conversations/${cid}`, third.token), 403);
check("third party reads message denied", await get(`conversations/${cid}/messages/m1`, third.token), 403);
check("third party sends message denied",
  await create(`conversations/${cid}/messages/m3`, third.token, { senderId: third.uid, text: "intruder", readBy: [third.uid] }), 403);
check("forged senderId denied",
  await create(`conversations/${cid}/messages/m4`, owner.token, { senderId: docOk.uid, text: "forged", readBy: [owner.uid] }), 403);
check("participant swap denied",
  await update(`conversations/${cid}`, owner.token, { participants: [owner.uid, third.uid] }), 403);
check("unauthenticated conversation read denied", await get(`conversations/${cid}`, null), 403);

// =====================================================================
// Synthetic owner / doctor / admin workflows (emulator-only fixtures;
// mirrors firebase_auth_service.saveUserProfile + admin_screen verify
// toggle + messaging_repository read-receipt writes).
// =====================================================================
const wfOwner = await signUp("slice-b-wf-owner");
const wfOwner2 = await signUp("slice-b-wf-owner2");
const wfDoctor = await signUp("slice-b-wf-doctor");
const wfBorn = await signUp("slice-b-wf-born-verified");
const wfAdmin = await signUp("slice-b-wf-admin");

// --- registration: owner profile ---
check("wf owner registers profile (role owner, unverified)",
  await create(`users/${wfOwner.uid}`, wfOwner.token, {
    displayName: "Synthetic WF Owner", email: "slice-b-wf-owner@example.com",
    role: "owner", verified: false, credentialStatus: "none" }), 200);
check("wf owner reads own profile", await get(`users/${wfOwner.uid}`, wfOwner.token), 200);
checkVal("wf owner profile role persisted",
  strField((await getJson(`users/${wfOwner.uid}`, wfOwner.token)).fields, "role"), "owner");
check("wf third party reads owner profile denied",
  await get(`users/${wfOwner.uid}`, third.token), 403);
check("wf owner edits own displayName",
  await update(`users/${wfOwner.uid}`, wfOwner.token, { displayName: "Synthetic WF Owner Jr" }), 200);
check("wf owner self-escalates to admin denied",
  await update(`users/${wfOwner.uid}`, wfOwner.token, { role: "admin" }), 403);
check("wf owner self-verifies profile denied",
  await update(`users/${wfOwner.uid}`, wfOwner.token, { verified: true }), 403);
check("wf owner creates profile for another uid denied",
  await create("users/slice-b-wf-ghost", wfOwner.token,
    { displayName: "Ghost", role: "owner", verified: false }), 403);
check("wf duplicate registration same email denied",
  await signUpStatus("slice-b-wf-owner"), 400);

// --- registration: doctor profile + directory entry (unverified) ---
check("wf doctor registers profile (pendingVerification)",
  await create(`users/${wfDoctor.uid}`, wfDoctor.token, {
    displayName: "Synthetic WF Doctor", email: "slice-b-wf-doctor@example.com",
    role: "doctor", verified: false, credentialStatus: "pendingVerification",
    clinic: "Synthetic Clinic", specialization: "Synthetic Surgery" }), 200);
check("wf doctor creates directory entry unverified",
  await create(`doctors/${wfDoctor.uid}`, wfDoctor.token, {
    name: "Synthetic WF Doctor", clinic: "Synthetic Clinic",
    specialization: "Synthetic Surgery", verified: false }), 200);
check("wf owner reads doctor directory entry",
  await get(`doctors/${wfDoctor.uid}`, wfOwner.token), 200);
checkVal("wf doctor directory verified=false before admin action",
  boolField((await getJson(`doctors/${wfDoctor.uid}`, wfOwner.token)).fields, "verified"), false);
check("wf doctor edits own clinic",
  await update(`doctors/${wfDoctor.uid}`, wfDoctor.token, { clinic: "Synthetic Clinic 2" }), 200);
check("wf doctor inflates own rating denied",
  await update(`doctors/${wfDoctor.uid}`, wfDoctor.token, { rating: 5 }), 403);
// Born-privileged registration attempts (no profile doc is created).
check("wf register as admin denied",
  await create(`users/${wfBorn.uid}`, wfBorn.token,
    { displayName: "Born Admin", role: "admin", verified: false }), 403);
check("wf register born-verified profile denied",
  await create(`users/${wfBorn.uid}`, wfBorn.token,
    { displayName: "Born Verified", role: "doctor", verified: true,
      credentialStatus: "pendingVerification" }), 403);
check("wf register born-verified directory entry denied",
  await create(`doctors/${wfBorn.uid}`, wfBorn.token,
    { name: "Born Verified", verified: true }), 403);

// --- admin verification workflow ---
// Admin role itself is granted out-of-band (console / existing admin);
// seed() with the emulator admin token models that grant.
await seed(`users/${wfAdmin.uid}`, { role: "admin", verified: false,
  displayName: "Synthetic WF Admin", email: "slice-b-wf-admin@example.com" });
check("wf admin lists users", await listStatus("users", wfAdmin.token), 200);
check("wf owner lists users denied", await listStatus("users", wfOwner.token), 403);
check("wf admin reads doctor profile", await get(`users/${wfDoctor.uid}`, wfAdmin.token), 200);
check("wf owner verifies doctor denied",
  await update(`doctors/${wfDoctor.uid}`, wfOwner.token, { verified: true }), 403);
check("wf doctor self-verifies denied (workflow)",
  await update(`doctors/${wfDoctor.uid}`, wfDoctor.token, { verified: true }), 403);
check("wf booking before admin verification denied",
  await create("appointments/wf-pre", wfOwner.token, appt(wfOwner.uid, wfDoctor.uid)), 403);
check("wf admin verifies doctor (directory toggle)",
  await update(`doctors/${wfDoctor.uid}`, wfAdmin.token, { verified: true }), 200);
check("wf admin marks credentialStatus verified",
  await update(`users/${wfDoctor.uid}`, wfAdmin.token, { credentialStatus: "verified" }), 200);
checkVal("wf doctor directory verified=true after admin action",
  boolField((await getJson(`doctors/${wfDoctor.uid}`, wfOwner.token)).fields, "verified"), true);

// --- booking lifecycle: accept -> complete ---
check("wf owner books verified doctor",
  await create("appointments/wf-a1", wfOwner.token, appt(wfOwner.uid, wfDoctor.uid)), 200);
check("wf owner confirms own appointment denied",
  await update("appointments/wf-a1", wfOwner.token, { status: "confirmed" }), 403);
check("wf doctor completes from requested denied",
  await update("appointments/wf-a1", wfDoctor.token, { status: "completed" }), 403);
check("wf doctor accepts (requested->confirmed)",
  await update("appointments/wf-a1", wfDoctor.token, { status: "confirmed" }), 200);
checkVal("wf appointment status confirmed persisted",
  strField((await getJson("appointments/wf-a1", wfOwner.token)).fields, "status"), "confirmed");
check("wf doctor completes (confirmed->completed)",
  await update("appointments/wf-a1", wfDoctor.token, { status: "completed" }), 200);
check("wf owner cancels completed denied",
  await update("appointments/wf-a1", wfOwner.token, { status: "cancelled" }), 403);
check("wf doctor re-accepts completed denied",
  await update("appointments/wf-a1", wfDoctor.token, { status: "confirmed" }), 403);

// --- booking lifecycle: doctor reject, owner cancel, admin cancel ---
check("wf owner books second appointment",
  await create("appointments/wf-a2", wfOwner.token, appt(wfOwner.uid, wfDoctor.uid)), 200);
check("wf doctor rejects (requested->cancelled)",
  await update("appointments/wf-a2", wfDoctor.token, { status: "cancelled" }), 200);
check("wf owner cancels already-cancelled denied",
  await update("appointments/wf-a2", wfOwner.token, { status: "cancelled" }), 403);
check("wf owner books third appointment",
  await create("appointments/wf-a3", wfOwner.token, appt(wfOwner.uid, wfDoctor.uid)), 200);
check("wf owner cancels requested appointment",
  await update("appointments/wf-a3", wfOwner.token, { status: "cancelled" }), 200);
check("wf owner books fourth appointment",
  await create("appointments/wf-a4", wfOwner.token, appt(wfOwner.uid, wfDoctor.uid)), 200);
check("wf admin reads appointment", await get("appointments/wf-a4", wfAdmin.token), 200);
check("wf admin cancels appointment (status-only)",
  await update("appointments/wf-a4", wfAdmin.token, { status: "cancelled" }), 200);

// --- messaging both ways + read receipts ---
const wfParts = [wfOwner.uid, wfDoctor.uid].sort();
const wfCid = wfParts.join("_");
check("wf owner opens conversation with verified doctor",
  await create(`conversations/${wfCid}`, wfOwner.token, {
    participants: wfParts,
    participantNames: { [wfOwner.uid]: "Synthetic WF Owner", [wfDoctor.uid]: "Synthetic WF Doctor" },
    lastMessage: "", lastSenderId: null,
    unreadCounts: { [wfOwner.uid]: 0, [wfDoctor.uid]: 0 }, mutedBy: [] }), 200);
check("wf owner sends message",
  await create(`conversations/${wfCid}/messages/w1`, wfOwner.token,
    { senderId: wfOwner.uid, text: "synthetic wf hello", readBy: [wfOwner.uid] }), 200);
check("wf owner updates conversation preview/unread",
  await update(`conversations/${wfCid}`, wfOwner.token, {
    lastMessage: "synthetic wf hello", lastSenderId: wfOwner.uid,
    unreadCounts: { [wfOwner.uid]: 0, [wfDoctor.uid]: 1 } }), 200);
checkVal("wf message readBy is sender-only before doctor reads",
  arrField((await getJson(`conversations/${wfCid}/messages/w1`, wfDoctor.token)).fields, "readBy"),
  [wfOwner.uid]);
check("wf doctor marks message read (receipt)",
  await update(`conversations/${wfCid}/messages/w1`, wfDoctor.token,
    { readBy: [wfOwner.uid, wfDoctor.uid] }), 200);
checkVal("wf read receipt persisted for owner",
  arrField((await getJson(`conversations/${wfCid}/messages/w1`, wfOwner.token)).fields, "readBy")
    .includes(wfDoctor.uid), true);
check("wf doctor replies",
  await create(`conversations/${wfCid}/messages/w2`, wfDoctor.token,
    { senderId: wfDoctor.uid, text: "synthetic wf reply", readBy: [wfDoctor.uid] }), 200);
check("wf owner marks reply read (receipt)",
  await update(`conversations/${wfCid}/messages/w2`, wfOwner.token,
    { readBy: [wfDoctor.uid, wfOwner.uid] }), 200);
check("wf doctor resets own unread count",
  await update(`conversations/${wfCid}`, wfDoctor.token,
    { unreadCounts: { [wfOwner.uid]: 0, [wfDoctor.uid]: 0 } }), 200);
check("wf participant edits message text denied",
  await update(`conversations/${wfCid}/messages/w1`, wfOwner.token, { text: "tampered" }), 403);
check("wf participant clears readBy denied",
  await update(`conversations/${wfCid}/messages/w1`, wfOwner.token, { readBy: [] }), 403);
check("wf third party marks message read denied",
  await update(`conversations/${wfCid}/messages/w1`, third.token,
    { readBy: [wfOwner.uid, wfDoctor.uid, third.uid] }), 403);
check("wf participant deletes message denied",
  await del(`conversations/${wfCid}/messages/w1`, wfOwner.token), 403);

// --- logout / account-switch isolation ---
check("wf sign-in with wrong password denied",
  (await signIn("slice-b-wf-owner", "Wrong-1!")).status, 400);
// Logout: token discarded -> unauthenticated requests are denied.
check("wf logged-out read of profile denied", await get(`users/${wfOwner.uid}`, null), 403);
check("wf logged-out read of appointment denied", await get("appointments/wf-a1", null), 403);
check("wf logged-out read of conversation denied",
  await get(`conversations/${wfCid}`, null), 403);
// Switch to a second owner account: no access to the first owner's data.
check("wf second owner registers profile",
  await create(`users/${wfOwner2.uid}`, wfOwner2.token, {
    displayName: "Synthetic WF Owner Two", email: "slice-b-wf-owner2@example.com",
    role: "owner", verified: false, credentialStatus: "none" }), 200);
const wfOwner2Session = await signIn("slice-b-wf-owner2");
check("wf second owner sign-in", wfOwner2Session.status, 200);
check("wf switched account reads first owner profile denied",
  await get(`users/${wfOwner.uid}`, wfOwner2Session.token), 403);
check("wf switched account reads first owner appointment denied",
  await get("appointments/wf-a1", wfOwner2Session.token), 403);
check("wf switched account reads conversation denied",
  await get(`conversations/${wfCid}`, wfOwner2Session.token), 403);
const wfOwner2Query = await queryEq("appointments", "ownerUid", wfOwner2.uid, wfOwner2Session.token);
check("wf switched account queries own appointments", wfOwner2Query.status, 200);
checkVal("wf switched account sees none of first owner's appointments",
  wfOwner2Query.ids.includes("wf-a1"), false);
check("wf switched account queries first owner's appointments denied",
  (await queryEq("appointments", "ownerUid", wfOwner.uid, wfOwner2Session.token)).status, 403);

// --- persistence across re-sign-in / session refresh ---
const wfOwnerSession = await signIn("slice-b-wf-owner");
check("wf owner re-sign-in after switch", wfOwnerSession.status, 200);
checkVal("wf re-sign-in returns same uid", wfOwnerSession.uid, wfOwner.uid);
checkVal("wf profile edit persisted across sessions",
  strField((await getJson(`users/${wfOwner.uid}`, wfOwnerSession.token)).fields, "displayName"),
  "Synthetic WF Owner Jr");
checkVal("wf completed appointment persisted across sessions",
  strField((await getJson("appointments/wf-a1", wfOwnerSession.token)).fields, "status"),
  "completed");
checkVal("wf read receipt persisted across sessions",
  arrField((await getJson(`conversations/${wfCid}/messages/w2`, wfOwnerSession.token)).fields, "readBy")
    .includes(wfOwner.uid), true);
const wfOwnerQuery = await queryEq("appointments", "ownerUid", wfOwner.uid, wfOwnerSession.token);
check("wf owner queries own appointments", wfOwnerQuery.status, 200);
checkVal("wf owner query returns all four workflow appointments",
  ["wf-a1", "wf-a2", "wf-a3", "wf-a4"].every((id) => wfOwnerQuery.ids.includes(id)), true);
const wfRefreshed = await refreshSession(wfOwner.refreshToken);
check("wf refresh-token exchange (session persistence)", wfRefreshed.status, 200);
check("wf refreshed session reads profile",
  await get(`users/${wfOwner.uid}`, wfRefreshed.token), 200);
const wfDoctorSession = await signIn("slice-b-wf-doctor");
check("wf doctor re-sign-in", wfDoctorSession.status, 200);
const wfDoctorQuery = await queryEq("appointments", "doctorId", wfDoctor.uid, wfDoctorSession.token);
check("wf doctor queries addressed appointments", wfDoctorQuery.status, 200);
checkVal("wf doctor query includes completed appointment",
  wfDoctorQuery.ids.includes("wf-a1"), true);
checkVal("wf doctor verification persisted across sessions",
  boolField((await getJson(`doctors/${wfDoctor.uid}`, wfDoctorSession.token)).fields, "verified"),
  true);

console.log(`\n${pass}/${pass + fail} rules checks passed`);
process.exit(fail ? 1 : 0);
