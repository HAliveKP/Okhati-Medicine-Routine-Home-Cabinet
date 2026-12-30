const assert = require('node:assert/strict');
const { after, test } = require('node:test');
const { initializeApp, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const projectId = process.env.GCLOUD_PROJECT || 'okhati-130c5';
const app = getApps()[0] || initializeApp({ projectId });
const auth = getAuth(app);
const db = getFirestore(app);
const functionsHost = process.env.FUNCTIONS_EMULATOR_HOST || '127.0.0.1:5001';
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const apiKey = 'fake-api-key';

async function createUserAndToken(uid) {
  const email = `${uid}@okhati.test`;
  const password = 'test-password-283!';
  await auth.createUser({ uid, email, password, displayName: uid });
  const response = await fetch(
    `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${apiKey}`,
    {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    },
  );
  const body = await response.json();
  assert.equal(response.ok, true, JSON.stringify(body));
  return body.idToken;
}

async function requestAsUser(path, token, method = 'GET', body) {
  const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
  const response = await fetch(
    `http://${firestoreHost}/v1/projects/${projectId}/databases/(default)/documents/${path}`,
    {
      method,
      headers: {
        authorization: `Bearer ${token}`,
        ...(body ? { 'content-type': 'application/json' } : {}),
      },
      ...(body ? { body: JSON.stringify(body) } : {}),
    },
  );
  return response;
}

async function callFunction(name, data, token) {
  const response = await fetch(
    `http://${functionsHost}/${projectId}/us-central1/${name}`,
    {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ data }),
    },
  );
  return { status: response.status, body: await response.json() };
}

after(async () => {
  await auth.deleteUser('us38-invite-owner');
  await auth.deleteUser('us38-invite-member');
  await auth.deleteUser('us38-invite-outsider');
});

test('owner creates a unique invite and another user redeems it once', async () => {
  const ownerId = 'us38-invite-owner';
  const memberId = 'us38-invite-member';
  const outsiderId = 'us38-invite-outsider';
  const tokens = {};
  for (const uid of [ownerId, memberId, outsiderId]) {
    tokens[uid] = await createUserAndToken(uid);
    await db.collection('users').doc(uid).set({
      uid,
      displayName: uid,
      email: `${uid}@okhati.test`,
    });
  }
  const ownerToken = tokens[ownerId];
  const memberToken = tokens[memberId];
  const outsiderToken = tokens[outsiderId];

  const created = await callFunction('createInvite', { role: 'viewer' }, ownerToken);
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const invite = created.body.result;
  assert.match(invite.code, /^\d{6}$/);
  assert.equal(invite.role, 'viewer');
  assert.ok(invite.expiresAt > Date.now());

  const outsider = await callFunction(
    'createInvite', { familyId: invite.familyId, role: 'editor' }, outsiderToken,
  );
  assert.equal(outsider.body.error.status, 'PERMISSION_DENIED');

  const redeemed = await callFunction(
    'redeemInvite', { code: invite.code }, memberToken,
  );
  assert.equal(redeemed.status, 200, JSON.stringify(redeemed.body));
  assert.equal(redeemed.body.result.familyId, invite.familyId);
  assert.equal(redeemed.body.result.role, 'viewer');
  assert.equal((await db.collection('users').doc(memberId).get()).get('familyId'), invite.familyId);
  assert.equal(
    (await db.collection('families').doc(invite.familyId).collection('members').doc(memberId).get()).get('role'),
    'viewer',
  );
  assert.equal((await db.collection('familyInvites').doc(invite.code).get()).get('usedBy'), memberId);
  await db.collection('users').doc(ownerId).collection('medicines').doc('private-medicine').set({
    name: 'Private medicine',
  });
  const memberRead = await requestAsUser(
    `users/${ownerId}/medicines/private-medicine`, memberToken,
  );
  assert.equal(memberRead.status, 200, await memberRead.text());
  const outsiderRead = await requestAsUser(
    `users/${ownerId}/medicines/private-medicine`, outsiderToken,
  );
  assert.equal(outsiderRead.status, 403);
  const memberWrite = await requestAsUser(
    `users/${ownerId}/medicines/private-medicine?updateMask.fieldPaths=name`,
    memberToken,
    'PATCH',
    { fields: { name: { stringValue: 'Changed' } } },
  );
  assert.equal(memberWrite.status, 403);

  const secondRedemption = await callFunction(
    'redeemInvite', { code: invite.code }, outsiderToken,
  );
  assert.equal(secondRedemption.body.error.status, 'ALREADY_EXISTS');
});

