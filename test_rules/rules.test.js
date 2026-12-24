const { test, before, after, beforeEach } = require('node:test');
const fs = require('fs');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, serverTimestamp } = require('firebase/firestore');

let env;
const as = (uid, claims) => env.authenticatedContext(uid, claims).firestore();
const user = (role) => ({ name: 'n', email: 'e@x.com', role, status: 'active' });

before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-sutra', firestore: { rules: fs.readFileSync('firestore.rules', 'utf8') } });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    await setDoc(doc(db, 'users/owner'), user('owner'));
    await setDoc(doc(db, 'users/buyer'), user('customer'));
    await setDoc(doc(db, 'users/other'), user('customer'));
    await setDoc(doc(db, 'stores/owner'), { name: 's', status: 'pending' });
    await setDoc(doc(db, 'conversations/buyer_owner'), { participants: ['buyer', 'owner'] });
  });
});

test('no self-made admin or role change', async () => {
  await assertFails(setDoc(doc(as('x'), 'users/x'), user('admin')));
  await assertSucceeds(setDoc(doc(as('x'), 'users/x'), user('customer')));
  await assertFails(updateDoc(doc(as('buyer'), 'users/buyer'), { role: 'owner' }));
});

test('only admin approves stores', async () => {
  await assertFails(updateDoc(doc(as('owner'), 'stores/owner'), { status: 'approved' }));
  await assertSucceeds(updateDoc(doc(as('boss', { admin: true }), 'stores/owner'), { status: 'approved' }));
});

test('pending store is hidden and cannot publish', async () => {
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'stores/owner')));
  await assertSucceeds(getDoc(doc(as('owner'), 'stores/owner')));
  await assertFails(setDoc(doc(as('owner'), 'products/p'), { storeId: 'owner', storeName: 's', storeActive: true, hidden: false, price: 1 }));
});

test('chats are private and sender cannot be faked', async () => {
  await assertFails(getDoc(doc(as('other'), 'conversations/buyer_owner')));
  await assertSucceeds(getDoc(doc(as('buyer'), 'conversations/buyer_owner')));
  const message = (senderId) => ({ senderId, text: 'hi', createdAt: serverTimestamp() });
  await assertFails(setDoc(doc(as('buyer'), 'conversations/buyer_owner/messages/1'), message('owner')));
  await assertSucceeds(setDoc(doc(as('buyer'), 'conversations/buyer_owner/messages/2'), message('buyer')));
});
