import fs from 'node:fs';
import path from 'node:path';
import test, { before, after } from 'node:test';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { collection, deleteField, doc, getDoc, setDoc, updateDoc, runTransaction, Timestamp, serverTimestamp } from 'firebase/firestore';

const here = path.dirname(fileURLToPath(import.meta.url));
const projectId = 'demo-vetaware-ai';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: fs.readFileSync(path.join(here, '..', 'firestore.rules'), 'utf8') },
  });
});
after(async () => { await env.cleanup(); });

const petData = (uid, name = 'Milo') => ({ ownerUid: uid, name, nameLower: name.toLowerCase(), breed: 'Mixed', breedLower: 'mixed', age: 3, isVaccinated: false, isFavorite: false, notes: '', imagePath: '', imageBase64: null });

test('owner data is private and profile privilege fields are blocked', async () => {
  const owner = env.authenticatedContext('owner-a', { email: 'a@example.test' }).firestore();
  const other = env.authenticatedContext('owner-b', { email: 'b@example.test' }).firestore();
  await assertSucceeds(setDoc(doc(owner, 'users/owner-a/pets/pet-a'), petData('owner-a')));
  await assertFails(getDoc(doc(other, 'users/owner-a/pets/pet-a')));
  await assertFails(setDoc(doc(owner, 'users/owner-a'), { displayName: 'Owner', email: 'a@example.test', isAdmin: true }));
});

test('applicant cannot approve themselves or publish a provider', async () => {
  const db = env.authenticatedContext('applicant', { email: 'applicant@example.test' }).firestore();
  const application = doc(db, 'veterinarianApplications/applicant');
  await assertSucceeds(setDoc(application, { applicantUid: 'applicant', displayName: 'Dr Applicant', email: 'applicant@example.test', phone: '555-0100', clinicName: 'Practice', qualifications: 'DVM', experienceYears: 2, applicationStatus: 'pending' }));
  await assertFails(updateDoc(application, { applicationStatus: 'approved' }));
  await assertFails(setDoc(doc(db, 'veterinarians/self'), { ownerUid: 'applicant', displayName: 'Dr Applicant', clinicName: 'Practice', isVerified: true, isActive: true }));
});

test('owner transaction reserves one slot with one appointment and reminder', async () => {
  const uid = 'booking-owner';
  const vetId = 'approved-vet';
  const slotId = String(Math.ceil((Date.now() + 3_600_000) / 1_800_000) * 1_800_000);
  const start = Timestamp.fromMillis(Number(slotId));
  const end = Timestamp.fromMillis(Number(slotId) + 1_800_000);
  await env.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    await setDoc(doc(admin, `users/${uid}/pets/pet-1`), petData(uid, 'Milo'));
    await setDoc(doc(admin, `veterinarians/${vetId}`), { ownerUid: 'vet-user', displayName: 'Dr Example', clinicName: 'Example Clinic', isVerified: true, isActive: true });
    await setDoc(doc(admin, `veterinarians/${vetId}/availabilitySlots/${slotId}`), { startAt: start, endAt: end, localOffsetMinutes: 0, status: 'available' });
  });
  const owner = env.authenticatedContext(uid).firestore();
  const appointment = doc(collection(owner, 'appointments'));
  const slot = doc(owner, `veterinarians/${vetId}/availabilitySlots/${slotId}`);
  const reminder = doc(owner, `users/${uid}/reminders/appointment_${appointment.id}`);
  await assertSucceeds(runTransaction(owner, async (tx) => {
    const slotSnapshot = await tx.get(slot);
    if (slotSnapshot.data().status !== 'available') throw new Error('slot conflict');
    tx.set(appointment, {
      ownerUid: uid, petId: 'pet-1', petNameSnapshot: 'Milo', vetId,
      vetNameSnapshot: 'Dr Example', clinicNameSnapshot: 'Example Clinic', slotId,
      startAt: slotSnapshot.data().startAt, endAt: slotSnapshot.data().endAt,
      reason: 'Annual check-up', ownerNotes: '', status: 'requested',
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    tx.update(slot, { status: 'reserved', appointmentId: appointment.id, reservedByUid: uid, updatedAt: serverTimestamp() });
    tx.set(reminder, { ownerUid: uid, petId: 'pet-1', title: 'Appointment at Example Clinic', description: 'Appointment request submitted.', type: 'appointment', appointmentId: appointment.id, dueAt: start, status: 'pending', createdAt: serverTimestamp(), updatedAt: serverTimestamp() });
  }));
  await assertFails(runTransaction(owner, async (tx) => {
    const slotSnapshot = await tx.get(slot);
    tx.update(slot, { status: 'reserved', appointmentId: 'duplicate', reservedByUid: uid });
    tx.set(doc(collection(owner, 'appointments')), { ownerUid: uid, petId: 'pet-1', petNameSnapshot: 'Milo', vetId, vetNameSnapshot: 'Dr Example', clinicNameSnapshot: 'Example Clinic', slotId, startAt: slotSnapshot.data().startAt, endAt: slotSnapshot.data().endAt, reason: 'Duplicate', ownerNotes: '', status: 'requested' });
  }));
});

test('only linked provider can confirm and book its own requested slot', async () => {
  const uid = 'provider-owner';
  const vetId = 'provider-vet';
  const slotId = String(Math.ceil((Date.now() + 7_200_000) / 1_800_000) * 1_800_000);
  const start = Timestamp.fromMillis(Number(slotId));
  const end = Timestamp.fromMillis(Number(slotId) + 1_800_000);
  const appointmentId = 'request-1';
  await env.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    await setDoc(doc(admin, `veterinarians/${vetId}`), { ownerUid: uid, displayName: 'Dr Example', clinicName: 'Practice', isVerified: true, isActive: true });
    await setDoc(doc(admin, `veterinarians/${vetId}/availabilitySlots/${slotId}`), { startAt: start, endAt: end, localOffsetMinutes: 0, status: 'reserved', appointmentId, reservedByUid: 'booking-owner' });
    await setDoc(doc(admin, `appointments/${appointmentId}`), { ownerUid: 'booking-owner', petId: 'pet-1', petNameSnapshot: 'Milo', vetId, vetNameSnapshot: 'Dr Example', clinicNameSnapshot: 'Practice', slotId, startAt: start, endAt: end, reason: 'Check-up', ownerNotes: '', status: 'requested' });
    await setDoc(doc(admin, 'users/booking-owner/reminders/appointment_request-1'), { ownerUid: 'booking-owner', petId: 'pet-1', title: 'Appointment reminder', description: 'Requested', type: 'appointment', appointmentId, dueAt: start, status: 'pending' });
  });
  const provider = env.authenticatedContext(uid).firestore();
  const appointment = doc(provider, `appointments/${appointmentId}`);
  const slot = doc(provider, `veterinarians/${vetId}/availabilitySlots/${slotId}`);
  const reminder = doc(provider, 'users/booking-owner/reminders/appointment_request-1');
  await assertSucceeds(runTransaction(provider, async (tx) => {
    await tx.get(appointment); await tx.get(slot); const reminderSnapshot = await tx.get(reminder);
    tx.update(appointment, { status: 'confirmed', providerResponse: '', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() });
    tx.update(slot, { status: 'booked', updatedAt: serverTimestamp() });
    if (reminderSnapshot.exists()) tx.update(reminder, { status: 'pending', description: 'Appointment status: confirmed.', updatedAt: serverTimestamp() });
  }));
  const owner = env.authenticatedContext('booking-owner').firestore();
  const ownerAppointment = doc(owner, `appointments/${appointmentId}`);
  const ownerSlot = doc(owner, `veterinarians/${vetId}/availabilitySlots/${slotId}`);
  const ownerReminder = doc(owner, 'users/booking-owner/reminders/appointment_request-1');
  await assertSucceeds(runTransaction(owner, async (tx) => {
    await tx.get(ownerAppointment); await tx.get(ownerSlot); const reminderSnapshot = await tx.get(ownerReminder);
    tx.update(ownerAppointment, { status: 'cancelled_by_owner', updatedAt: serverTimestamp() });
    tx.update(ownerSlot, { status: 'available', appointmentId: deleteField(), reservedByUid: deleteField(), updatedAt: serverTimestamp() });
    if (reminderSnapshot.exists()) tx.update(ownerReminder, { status: 'dismissed', updatedAt: serverTimestamp() });
  }));
  await assertSucceeds(getDoc(ownerAppointment));
  const unrelated = env.authenticatedContext('other-vet').firestore();
  await assertFails(updateDoc(doc(unrelated, `appointments/${appointmentId}`), { status: 'rejected' }));
});
