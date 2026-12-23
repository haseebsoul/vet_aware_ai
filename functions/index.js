"use strict";
/**
 * VetAware AI — Cloud Functions (2nd gen, firebase-functions v5).
 *
 * Security model
 *  - No provider key ever reaches the client. GEMINI_API_KEY lives only
 *    in Secret Manager:  firebase functions:secrets:set GEMINI_API_KEY
 *  - aiChat is an authenticated callable with an explicit consent gate
 *    and a per-user rate limit. Without the secret it fails honestly
 *    with HttpsError('unimplemented', ..., {code: 'unconfigured'})
 *    (HTTP 501) so the client can fall back to guided triage.
 *  - Admin callables require the `admin: true` custom claim (set by
 *    updateUserRole / Firebase console), never a client-writable field.
 *  - Triggers are idempotent: notification/audit document ids are
 *    deterministic (event id / entity id), so at-least-once redelivery
 *    does not duplicate notifications, pushes or audit entries.
 *  - Audit logs record metadata only — never message/report content.
 *
 * Deploying requires the Blaze plan (see docs/FIREBASE_SCHEMA.md).
 */
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");
const {defineSecret, defineString} = require("firebase-functions/params");
const {setGlobalOptions} = require("firebase-functions/v2");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");

admin.initializeApp();
setGlobalOptions({maxInstances: 10});

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const Timestamp = admin.firestore.Timestamp;

const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");
const GEMINI_MODEL = defineString("GEMINI_MODEL", {
  default: "gemini-2.0-flash",
  description: "Gemini model id used by the aiChat proxy.",
});

const DAY_MS = 24 * 60 * 60 * 1000;
const NOTIFICATION_TTL_MS = 90 * DAY_MS;
const AUDIT_TTL_MS = 730 * DAY_MS; // 2 years

// ---------------------------------------------------------------- helpers

function sanitizeId(id) {
  return String(id).replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 180);
}

function isRealUid(value) {
  // Sample doctor ids / placeholders are not Firebase uids.
  return typeof value === "string" && value.length >= 20 &&
    !value.startsWith("sample") && value !== "guest";
}

/** Append an audit entry. Deterministic id => idempotent on redelivery. */
async function audit(id, action, actorUid, targetUid, metadata = {}) {
  try {
    await db.collection("auditLogs").doc(sanitizeId(id)).create({
      action,
      actorUid: actorUid || null,
      targetUid: targetUid || null,
      metadata,
      createdAt: FieldValue.serverTimestamp(),
      expireAt: Timestamp.fromMillis(Date.now() + AUDIT_TTL_MS),
    });
  } catch (e) {
    if (e.code !== 6 /* ALREADY_EXISTS */) {
      logger.error("audit write failed", {action, error: e.message});
    }
  }
}

/**
 * Create (or claim) a notification in users/{uid}/notifications and send
 * an FCM push exactly once. The client writes the same deterministic ids
 * (e.g. msg_<messageId>), so whichever side lands first wins and the
 * other dedupes; `pushClaimed` guarantees a single push.
 */
async function notify(uid, id, {kind, title, body, senderUid}) {
  if (!isRealUid(uid)) return;
  const ref = db.collection("users").doc(uid)
    .collection("notifications").doc(sanitizeId(id));
  let claimed = false;
  try {
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (snap.exists && snap.data().pushClaimed) return;
      claimed = true;
      tx.set(ref, {
        kind,
        title: String(title).slice(0, 200),
        body: String(body).slice(0, 1000),
        read: snap.exists ? snap.data().read === true : false,
        dedupeKey: sanitizeId(id),
        senderUid: senderUid || null,
        pushClaimed: true,
        createdAt: snap.exists && snap.data().createdAt ?
          snap.data().createdAt : FieldValue.serverTimestamp(),
        expireAt: Timestamp.fromMillis(Date.now() + NOTIFICATION_TTL_MS),
      }, {merge: true});
    });
  } catch (e) {
    logger.error("notify write failed", {uid, error: e.message});
    return;
  }
  if (!claimed) return;

  // Best-effort FCM push to the recipient's registered devices.
  try {
    const userSnap = await db.collection("users").doc(uid).get();
    const tokens = (userSnap.data() || {}).fcmTokens || [];
    if (!Array.isArray(tokens) || tokens.length === 0) return;
    const res = await admin.messaging().sendEachForMulticast({
      tokens: tokens.slice(0, 10),
      notification: {title: String(title).slice(0, 200),
        body: String(body).slice(0, 1000)},
      data: {kind: String(kind), dedupeKey: sanitizeId(id)},
    });
    const dead = [];
    res.responses.forEach((r, i) => {
      if (!r.success && r.error && (
        r.error.code === "messaging/registration-token-not-registered" ||
        r.error.code === "messaging/invalid-registration-token")) {
        dead.push(tokens[i]);
      }
    });
    if (dead.length) {
      await db.collection("users").doc(uid).update({
        fcmTokens: FieldValue.arrayRemove(...dead),
      });
    }
  } catch (e) {
    logger.warn("push failed (notification center still updated)",
      {uid, error: e.message});
  }
}

function requireAuth(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  return request.auth.uid;
}

function requireAdmin(request) {
  requireAuth(request);
  if (request.auth.token.admin !== true) {
    throw new HttpsError("permission-denied",
      "Admin custom claim required. Ask an existing admin to grant it " +
      "via updateUserRole; a Firestore role field alone is not enough.");
  }
  return request.auth.uid;
}

// ------------------------------------------------------------------ aiChat

const AI_RATE_LIMIT_PER_MINUTE = 10;
const AI_RATE_LIMIT_PER_DAY = 200;

async function enforceAiRateLimit(uid) {
  const ref = db.collection("_rateLimits").doc(`aiChat_${uid}`);
  const now = Date.now();
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const d = snap.exists ? snap.data() : {};
    const minuteStart = now - (now % 60000);
    const dayStart = now - (now % DAY_MS);
    const minuteCount = d.minuteStart === minuteStart ? d.minuteCount : 0;
    const dayCount = d.dayStart === dayStart ? d.dayCount : 0;
    if (minuteCount >= AI_RATE_LIMIT_PER_MINUTE ||
        dayCount >= AI_RATE_LIMIT_PER_DAY) {
      throw new HttpsError("resource-exhausted",
        "AI rate limit reached. Please wait and try again.");
    }
    tx.set(ref, {
      uid,
      minuteStart, minuteCount: minuteCount + 1,
      dayStart, dayCount: dayCount + 1,
      expireAt: Timestamp.fromMillis(now + 2 * DAY_MS),
    });
  });
}

exports.aiChat = onCall(
  {secrets: [GEMINI_API_KEY], timeoutSeconds: 60, memory: "256MiB"},
  async (request) => {
    const uid = requireAuth(request);
    const data = request.data || {};

    // Consent gate: explicit per-request consent and an explicit
    // persisted profile opt-in are both required.
    if (data.consent !== true) {
      throw new HttpsError("failed-precondition",
        "Consent is required before external AI processing.",
        {code: "consent-required"});
    }
    const profile = await db.collection("users").doc(uid).get();
    if (!profile.exists || profile.data().aiConsent !== true) {
      throw new HttpsError("failed-precondition",
        "AI processing requires an explicit profile opt-in (aiConsent=true).",
        {code: "consent-required"});
    }

    const messages = Array.isArray(data.messages) ? data.messages : [];
    if (messages.length === 0 || messages.length > 20) {
      throw new HttpsError("invalid-argument",
        "messages must contain 1-20 entries.");
    }
    let totalChars = 0;
    for (const m of messages) {
      if (!m || !["user", "assistant", "system"].includes(m.role) ||
          typeof m.content !== "string" || m.content.length > 4000) {
        throw new HttpsError("invalid-argument",
          "Each message needs role user|assistant|system and " +
          "content of at most 4000 characters.");
      }
      totalChars += m.content.length;
    }
    if (totalChars > 20000) {
      throw new HttpsError("invalid-argument", "Conversation too long.");
    }

    let apiKey = "";
    try {
      apiKey = GEMINI_API_KEY.value() || "";
    } catch (e) {
      apiKey = ""; // secret not set / not accessible
    }
    if (!apiKey) {
      // Honest 501: deployed but unconfigured. Client falls back to
      // on-device guided triage and must not claim live AI.
      throw new HttpsError("unimplemented",
        "AI provider not configured on the server " +
        "(GEMINI_API_KEY secret is not set).",
        {code: "unconfigured"});
    }

    await enforceAiRateLimit(uid);

    const model = GEMINI_MODEL.value();
    const systemText = [
      "You are VetAware AI, a pet-care assistant. Give general pet-care",
      "information only; you are not a veterinarian and must not give a",
      "definitive diagnosis or prescribe medication/dosages. Encourage",
      "seeing a licensed vet, and flag emergency signs (difficulty",
      "breathing, seizures, uncontrolled bleeding, toxin ingestion,",
      "collapse) as needing urgent in-person care.",
      ...messages.filter((m) => m.role === "system").map((m) => m.content),
    ].join(" ");
    const contents = messages
      .filter((m) => m.role !== "system")
      .map((m) => ({
        role: m.role === "assistant" ? "model" : "user",
        parts: [{text: m.content}],
      }));

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 30000);
    let resp;
    try {
      resp = await fetch(
        "https://generativelanguage.googleapis.com/v1beta/models/" +
          `${encodeURIComponent(model)}:generateContent`,
        {
          method: "POST",
          signal: controller.signal,
          headers: {
            "content-type": "application/json",
            "x-goog-api-key": apiKey,
          },
          body: JSON.stringify({
            systemInstruction: {parts: [{text: systemText}]},
            contents,
            generationConfig: {temperature: 0.4, maxOutputTokens: 1024},
          }),
        });
    } catch (e) {
      logger.error("gemini request failed", {error: e.message});
      throw new HttpsError("unavailable",
        "AI provider unreachable. Please try again later.");
    } finally {
      clearTimeout(timer);
    }
    if (!resp.ok) {
      // Never echo provider bodies (may contain key/project details).
      logger.error("gemini non-200", {status: resp.status, model});
      throw new HttpsError("unavailable",
        `AI provider error (HTTP ${resp.status}). Please try again later.`);
    }
    const json = await resp.json();
    const text = (((json.candidates || [])[0] || {}).content || {})
      .parts?.map((p) => p.text || "").join("").trim();
    if (!text) {
      throw new HttpsError("unavailable",
        "AI provider returned an empty response.");
    }
    await audit(`aiChat_${uid}_${Date.now()}`, "aiChat", uid, uid,
      {model, messageCount: messages.length});
    return {text, provider: "gemini", model};
  });

// ------------------------------------------------------------- appointments

exports.onAppointmentCreated = onDocumentCreated(
  "appointments/{appointmentId}",
  async (event) => {
    const a = event.data.data();
    const id = event.params.appointmentId;
    const when = `${a.dateIso || ""} ${a.slot || ""}`.trim();
    await notify(a.ownerUid, `appt_${id}_created_owner`, {
      kind: "appointment",
      title: "Appointment requested",
      body: `Your request${a.doctorName ? ` with ${a.doctorName}` : ""}` +
        `${when ? ` on ${when}` : ""} was saved` +
        `${a.isSampleDoctor ? " (sample doctor — demo request)" : ""}.`,
      senderUid: a.ownerUid,
    });
    if (!a.isSampleDoctor) {
      await notify(a.doctorId, `appt_${id}_created_doctor`, {
        kind: "appointment",
        title: "New appointment request",
        body: `A pet owner requested an appointment${when ? ` on ${when}` : ""}` +
          `${a.petName ? ` for ${a.petName}` : ""}.`,
        senderUid: a.ownerUid,
      });
    }
    await audit(`appt_created_${event.id}`, "appointment.created",
      a.ownerUid, a.doctorId, {appointmentId: id, status: a.status});
  });

exports.onAppointmentUpdated = onDocumentUpdated(
  "appointments/{appointmentId}",
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (before.status === after.status) return;
    const id = event.params.appointmentId;
    const label = {
      confirmed: "confirmed", completed: "completed",
      cancelled: "cancelled", requested: "requested",
    }[after.status] || after.status;
    // Notify both parties; deterministic per-event ids dedupe retries.
    for (const [uid, suffix] of [[after.ownerUid, "owner"],
      [after.isSampleDoctor ? null : after.doctorId, "doctor"]]) {
      if (!uid) continue;
      await notify(uid, `appt_${id}_${after.status}_${event.id}_${suffix}`, {
        kind: "appointment",
        title: `Appointment ${label}`,
        body: `Appointment on ${after.dateIso || ""} ${after.slot || ""}` +
          `${after.petName ? ` for ${after.petName}` : ""} is now ${label}.`,
        senderUid: null,
      });
    }
    await audit(`appt_updated_${event.id}`, "appointment.statusChanged",
      null, after.ownerUid,
      {appointmentId: id, from: before.status, to: after.status});
  });

// ----------------------------------------------------------------- messages

exports.onMessageCreated = onDocumentCreated(
  "conversations/{conversationId}/messages/{messageId}",
  async (event) => {
    const msg = event.data.data();
    const convoSnap = await db.collection("conversations")
      .doc(event.params.conversationId).get();
    if (!convoSnap.exists) return;
    const convo = convoSnap.data();
    const recipients = (convo.participants || [])
      .filter((p) => p !== msg.senderId);
    const senderName =
      (convo.participantNames || {})[msg.senderId] || "VetAware user";
    const preview = msg.text ||
      (msg.audioBase64 ? "Sent a voice note" : "Sent a photo");
    for (const uid of recipients) {
      // Same id the client uses (msg_<messageId>) => single notification.
      await notify(uid, `msg_${event.params.messageId}`, {
        kind: "message",
        title: `New message from ${senderName}`,
        body: preview,
        senderUid: msg.senderId,
      });
    }
  });

// Legacy top-level messages collection (doctor dashboard tab).
exports.onLegacyMessageCreated = onDocumentCreated(
  "messages/{messageId}",
  async (event) => {
    const msg = event.data.data();
    const recipients = (msg.participants || [])
      .filter((p) => p !== msg.senderUid);
    for (const uid of recipients) {
      await notify(uid, `msg_${event.params.messageId}`, {
        kind: "message",
        title: "New message",
        body: msg.text || "You have a new message.",
        senderUid: msg.senderUid,
      });
    }
  });

// ------------------------------------------------------------------- orders

const DELIVERY_FEE_PKR = 250; // mirror lib/screens/cart_screen.dart
const FREE_DELIVERY_THRESHOLD_PKR = 5000;

exports.onOrderCreated = onDocumentCreated(
  "users/{userId}/orders/{orderId}",
  async (event) => {
    const uid = event.params.userId;
    const orderId = event.params.orderId;
    const order = event.data.data();
    if (order.serverValidation) return; // already validated (idempotent)

    const problems = [];
    let subtotal = 0;
    const items = Array.isArray(order.items) ? order.items : [];
    if (items.length === 0 || items.length > 100) {
      problems.push("items must contain 1-100 entries");
    }
    for (const item of items) {
      const qty = Number(item && item.qty);
      const price = Number(item && item.pricePkr);
      if (!Number.isInteger(qty) || qty < 1 || qty > 100 ||
          !Number.isFinite(price) || price < 0) {
        problems.push(`invalid item ${item && item.productId}`);
        continue;
      }
      // Cross-check against the real catalogue when the product exists;
      // sample products are not in Firestore, so arithmetic is the
      // check for those (flagged via priceSource).
      if (item.productId) {
        const product = await db.collection("products")
          .doc(String(item.productId)).get();
        if (product.exists &&
            Number(product.data().pricePkr) !== price) {
          problems.push(
            `price mismatch for ${item.productId}: client ${price}, ` +
            `catalogue ${product.data().pricePkr}`);
        }
      }
      subtotal += qty * price;
    }
    const delivery = subtotal === 0 ||
      subtotal >= FREE_DELIVERY_THRESHOLD_PKR ? 0 : DELIVERY_FEE_PKR;
    if (Number(order.subtotalPkr) !== subtotal) {
      problems.push(
        `subtotal mismatch: client ${order.subtotalPkr}, server ${subtotal}`);
    }
    if (Number(order.deliveryPkr) !== delivery) {
      problems.push(
        `delivery mismatch: client ${order.deliveryPkr}, server ${delivery}`);
    }
    if (Number(order.totalPkr) !== subtotal + delivery) {
      problems.push(
        `total mismatch: client ${order.totalPkr}, ` +
        `server ${subtotal + delivery}`);
    }
    if (order.isSandbox !== true) {
      problems.push("order is not labelled sandbox; " +
        "real checkout must go through a payment provider");
    }

    const valid = problems.length === 0;
    await event.data.ref.update({
      serverValidation: {
        status: valid ? "verified" : "rejected",
        problems,
        serverSubtotalPkr: subtotal,
        serverDeliveryPkr: delivery,
        serverTotalPkr: subtotal + delivery,
        priceSource: "catalogue-if-present-else-client-sample",
        validatedAt: FieldValue.serverTimestamp(),
      },
      ...(valid ? {} : {status: "validation-failed"}),
    });
    await notify(uid, `order_${orderId}_created`, {
      kind: "order",
      title: valid ? "Sandbox order placed" : "Order needs attention",
      body: valid ?
        `Order ${orderId} totalling PKR ${subtotal + delivery} was ` +
          "recorded. Sandbox checkout — no payment was taken." :
        `Order ${orderId} failed server validation and will not be ` +
          "fulfilled. Please place it again.",
      senderUid: uid,
    });
    await audit(`order_created_${event.id}`, "order.created", uid, uid,
      {orderId, valid, totalPkr: subtotal + delivery});
  });

// ----------------------------------------------------------------- adoption

async function handleAdoption(event, applicantUid, listingId, label) {
  let listingOwnerUid = null;
  if (listingId) {
    const listing = await db.collection("adoptionListings")
      .doc(String(listingId)).get();
    if (listing.exists) {
      listingOwnerUid = listing.data().ownerUid ||
        listing.data().shelterUid || null;
    }
  }
  await notify(applicantUid, `adoption_${event.id}_applicant`, {
    kind: "system",
    title: "Adoption inquiry saved",
    body: `Your inquiry${label ? ` about ${label}` : ""} was recorded. ` +
      "Sample listings do not contact a real shelter.",
    senderUid: applicantUid,
  });
  if (listingOwnerUid && listingOwnerUid !== applicantUid) {
    await notify(listingOwnerUid, `adoption_${event.id}_owner`, {
      kind: "system",
      title: "New adoption application",
      body: `Someone applied${label ? ` for ${label}` : ""}.`,
      senderUid: applicantUid,
    });
  }
  await audit(`adoption_created_${event.id}`, "adoption.created",
    applicantUid, listingOwnerUid, {listingId: listingId || null});
}

// Shelter-facing schema.
exports.onAdoptionApplicationCreated = onDocumentCreated(
  "adoptionApplications/{applicationId}",
  async (event) => {
    const app = event.data.data();
    await handleAdoption(event, app.applicantUid, app.listingId,
      app.petName);
  });

// Actual current client schema (Discover screen).
exports.onAdoptionInquiryCreated = onDocumentCreated(
  "users/{userId}/adoptionInquiries/{inquiryId}",
  async (event) => {
    const inquiry = event.data.data();
    await handleAdoption(event, event.params.userId,
      inquiry.petId, inquiry.petName);
  });

// ------------------------------------------------------------ admin callables

exports.verifyDoctor = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const {doctorUid, verified} = request.data || {};
  if (!isRealUid(doctorUid) || typeof verified !== "boolean") {
    throw new HttpsError("invalid-argument",
      "doctorUid (string) and verified (boolean) are required.");
  }
  const user = await admin.auth().getUser(doctorUid); // fail before writes
  const userProfile = await db.collection("users").doc(doctorUid).get();
  const doctorProfile = await db.collection("doctors").doc(doctorUid).get();
  if (!userProfile.exists || userProfile.data().role !== "doctor" ||
      !doctorProfile.exists) {
    throw new HttpsError("failed-precondition",
      "Only a registered doctor account with a saved profile can be verified.");
  }
  const batch = db.batch();
  batch.set(db.collection("doctors").doc(doctorUid), {
    verified,
    verifiedAt: verified ? FieldValue.serverTimestamp() : null,
    verifiedBy: verified ? adminUid : null,
  }, {merge: true});
  batch.set(db.collection("users").doc(doctorUid), {
    credentialStatus: verified ? "verified" : "rejected",
    verified,
  }, {merge: true});
  await batch.commit();

  await admin.auth().setCustomUserClaims(doctorUid,
    {...(user.customClaims || {}), doctorVerified: verified});

  await notify(doctorUid,
    `doctor_verification_${doctorUid}_${verified}`, {
      kind: "security",
      title: verified ? "Doctor profile verified" :
        "Doctor verification not approved",
      body: verified ?
        "An admin verified your credentials. Your directory profile " +
          "now shows as verified." :
        "Your credentials were not approved. Please re-upload clear " +
          "documents or contact support.",
      senderUid: adminUid,
    });
  await audit(`verify_doctor_${doctorUid}_${Date.now()}`,
    "doctor.verify", adminUid, doctorUid, {verified});
  return {doctorUid, verified};
});

exports.updateUserRole = onCall(async (request) => {
  const adminUid = requireAdmin(request);
  const {uid, role} = request.data || {};
  if (!isRealUid(uid) ||
      !["owner", "doctor", "admin", "clinic", "shelter", "vendor"].includes(role)) {
    throw new HttpsError("invalid-argument",
      "uid and role (owner|doctor|admin|clinic|shelter|vendor) are required.");
  }
  if (uid === adminUid) {
    throw new HttpsError("failed-precondition",
      "Admins cannot change their own role (lockout protection).");
  }
  const user = await admin.auth().getUser(uid); // fail before writes
  const userRef = db.collection("users").doc(uid);
  const doctorRef = db.collection("doctors").doc(uid);
  const doctorProfile = await doctorRef.get();
  const batch = db.batch();
  batch.set(userRef, {
    role,
    ...(role === "doctor" ? {} : {
      verified: false,
      credentialStatus: "notApplicable",
    }),
  }, {merge: true});
  // A role change away from doctor must revoke both the Firestore
  // fallback and the Auth claim; either one alone would leave access.
  if (role !== "doctor" && doctorProfile.exists) {
    batch.set(doctorRef, {
      verified: false,
      verifiedAt: null,
      verifiedBy: null,
    }, {merge: true});
  }
  await batch.commit();

  const nextClaims = {
    ...(user.customClaims || {}),
    role,
    admin: role === "admin",
  };
  if (role !== "doctor") {
    delete nextClaims.doctorVerified;
  } else {
    nextClaims.doctorVerified =
      doctorProfile.exists && doctorProfile.data().verified === true;
  }
  await admin.auth().setCustomUserClaims(uid, nextClaims);
  await audit(`role_${uid}_${Date.now()}`, "user.roleChanged",
    adminUid, uid, {role});
  return {uid, role, note: "User must sign in again (or force-refresh " +
    "their ID token) for new claims to take effect."};
});

exports.deleteUserAccount = onCall(
  {timeoutSeconds: 300, memory: "512MiB"},
  async (request) => {
    const adminUid = requireAdmin(request);
    const {uid} = request.data || {};
    if (!isRealUid(uid)) {
      throw new HttpsError("invalid-argument", "uid is required.");
    }
    if (uid === adminUid) {
      throw new HttpsError("failed-precondition",
        "Admins cannot delete their own account through this callable.");
    }
    // Audit first: the entry survives the account it describes.
    await audit(`delete_user_${uid}_${Date.now()}`, "user.deleted",
      adminUid, uid, {});

    const deletions = [];
    const deleteQuery = async (query) => {
      const snap = await query.get();
      for (const doc of snap.docs) {
        deletions.push(db.recursiveDelete(doc.ref));
      }
    };
    await deleteQuery(db.collection("appointments")
      .where("ownerUid", "==", uid));
    await deleteQuery(db.collection("sharedReports")
      .where("ownerUid", "==", uid));
    await deleteQuery(db.collection("conversations")
      .where("participants", "array-contains", uid));
    await deleteQuery(db.collection("messages")
      .where("participants", "array-contains", uid));
    await deleteQuery(db.collection("petShares")
      .where("ownerUid", "==", uid));
    await deleteQuery(db.collection("lostFoundPosts")
      .where("ownerUid", "==", uid));
    await deleteQuery(db.collection("appointmentReviews")
      .where("ownerUid", "==", uid));
    await deleteQuery(db.collection("adoptionApplications")
      .where("applicantUid", "==", uid));
    deletions.push(db.recursiveDelete(db.collection("users").doc(uid)));
    deletions.push(db.recursiveDelete(db.collection("doctors").doc(uid)));
    await Promise.allSettled(deletions);

    // Storage prefix (no-op if the bucket/prefix does not exist).
    try {
      await admin.storage().bucket()
        .deleteFiles({prefix: `users/${uid}/`});
    } catch (e) {
      logger.warn("storage cleanup skipped", {uid, error: e.message});
    }

    try {
      await admin.auth().deleteUser(uid);
    } catch (e) {
      if (e.code !== "auth/user-not-found") throw e;
    }
    return {uid, deleted: true};
  });
