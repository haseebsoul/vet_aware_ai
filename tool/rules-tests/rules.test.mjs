// Slice B: Firestore security-rules emulator tests — appointment
// security + 1-1 messaging participants-only.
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

async function signUp(name) {
  const r = await fetch(`${AUTH}/accounts:signUp?key=fake-api-key`, {
    method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email: `${name}@example.com`, password: "Synthetic-1!", returnSecureToken: true }),
  });
  const b = await r.json();
  if (r.status !== 200) throw new Error(`signUp ${name}: ${r.status} ${JSON.stringify(b)}`);
  return { uid: b.localId, token: b.idToken };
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

console.log(`\n${pass}/${pass + fail} rules checks passed`);
process.exit(fail ? 1 : 0);
