const assert = require('node:assert/strict');
const { test } = require('node:test');
const { randomUUID } = require('node:crypto');
const { getApps, initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const project = process.env.GCLOUD_PROJECT || 'okhati-130c5';
const app = getApps()[0] || initializeApp({ projectId: project });
const db = getFirestore(app);
const auth = getAuth(app);
const host = process.env.FUNCTIONS_EMULATOR_HOST || '127.0.0.1:5001';
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';

async function token(uid) {
  const email = uid + '@okhati.test';
  const password = 'test-password-283!';
  await auth.createUser({ uid, email, password });
  const response = await fetch(
    'http://' + authHost + '/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake-api-key',
    { method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }) },
  );
  return (await response.json()).idToken;
}

async function manage(data, idToken) {
  const response = await fetch('http://' + host + '/' + project + '/us-central1/manageFamilyMember', {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: 'Bearer ' + idToken },
    body: JSON.stringify({ data }),
  });
  return { status: response.status, body: await response.json() };
}

test('only the owner can change roles or transfer, and members can leave', async () => {
  const suffix = randomUUID();
  const owner = 'owner-' + suffix;
  const member = 'member-' + suffix;
  const family = db.collection('families').doc();
  const members = family.collection('members');
  try {
    const ownerToken = await token(owner);
    const memberToken = await token(member);
    await family.set({ ownerUid: owner, memberUids: [owner, member] });
    await Promise.all([
      members.doc(owner).set({ role: 'owner' }),
      members.doc(member).set({ role: 'viewer' }),
      db.collection('users').doc(owner).set({ familyId: family.id }),
      db.collection('users').doc(member).set({ familyId: family.id }),
    ]);
    assert.equal((await manage({ action: 'remove', memberId: owner }, memberToken)).status, 403);
    assert.equal((await manage({ action: 'leave' }, ownerToken)).status, 400);
    assert.equal((await manage({ action: 'role', memberId: member, role: 'editor' }, ownerToken)).status, 200);
    assert.equal((await members.doc(member).get()).get('role'), 'editor');
    assert.equal((await manage({ action: 'transfer', memberId: member }, ownerToken)).status, 200);
    assert.equal((await family.get()).get('ownerUid'), member);
    assert.equal((await members.doc(owner).get()).get('role'), 'editor');
    assert.equal((await manage({ action: 'leave' }, ownerToken)).status, 200);
    assert.equal((await members.doc(owner).get()).exists, false);
    assert.equal((await db.collection('users').doc(owner).get()).get('familyId'), undefined);
  } finally {
    await Promise.all([owner, member].map(async (uid) => {
      await auth.deleteUser(uid).catch(() => {});
      await db.collection('users').doc(uid).delete();
      await members.doc(uid).delete();
    }));
    await family.delete();
  }
});
