import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
} from 'firebase/firestore';
import { GUEST, HOST } from './helpers.ts';

let env: RulesTestEnvironment;
const expiresAt = Timestamp.fromMillis(Date.now() + 3_600_000);
before(async () => {
  const rules = readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8');
  env = await initializeTestEnvironment({ projectId: 'demo-rules', firestore: { rules } });
});
after(() => env.cleanup());

const as = (uid: string | null) =>
  (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();
const swipe = (uid: string, placeId = 'p_1', extra: object = {}) => ({
  uid,
  deck: 2,
  placeId,
  liked: true,
  expiresAt,
  ...extra,
});
const swipeRef = (uid: string, placeId = 'p_1', owner = uid, deck = 2) =>
  doc(as(uid), `sessions/s/swipes/${owner}_${deck}_${placeId}`);

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (admin) => {
    const db = admin.firestore();
    const session = { hostUid: HOST, guestUid: GUEST, deck: 2, placeIds: ['p_1', 'p_2'], expiresAt };
    await setDoc(doc(db, 'sessions/s'), session);
    await setDoc(doc(db, 'sessions/old'), { ...session, expiresAt: Timestamp.fromMillis(1000) });
    await setDoc(doc(db, 'sessions/s/private/origin'), { lat: 1, lng: 2 });
    for (const uid of [HOST, GUEST]) {
      await setDoc(doc(db, `sessions/s/members/${uid}`), { name: uid, finishedDeck: 0, leftAt: null });
    }
    await setDoc(doc(db, 'sessions/s/matches/2_p_2'), { deck: 2, placeId: 'p_2' });
    await setDoc(doc(db, `sessions/s/swipes/${GUEST}_2_p_2`), swipe(GUEST, 'p_2'));
  });
});

test('only the two members can read a session', async () => {
  for (const uid of [HOST, GUEST]) {
    await assertSucceeds(getDoc(doc(as(uid), 'sessions/s')));
    await assertSucceeds(getDocs(collection(as(uid), 'sessions/s/members')));
    await assertSucceeds(getDocs(collection(as(uid), 'sessions/s/matches')));
    await assertFails(getDoc(doc(as(uid), 'sessions/s/private/origin')));
    await assertFails(getDocs(collection(as(uid), 'sessions')));
  }
  for (const uid of ['stranger', null]) {
    await assertFails(getDoc(doc(as(uid), 'sessions/s')));
    await assertFails(getDocs(collection(as(uid), 'sessions/s/members')));
    await assertFails(getDocs(collection(as(uid), 'sessions/s/matches')));
  }
});

test('nobody can read their partner’s swipes', async () => {
  const swipes = (uid: string) => collection(as(uid), 'sessions/s/swipes');
  await assertSucceeds(getDocs(query(swipes(GUEST), where('uid', '==', GUEST))));
  await assertFails(getDocs(query(swipes(HOST), where('uid', '==', GUEST))));
  await assertFails(getDocs(swipes(HOST)));
  await assertFails(getDoc(doc(as(HOST), `sessions/s/swipes/${GUEST}_2_p_2`)));
});

test('a swipe counts once, for yourself, on a card in this deck', async () => {
  await assertSucceeds(setDoc(swipeRef(HOST), swipe(HOST)));
  await assertFails(setDoc(swipeRef(HOST), swipe(HOST, 'p_1', { liked: false })));
  await assertFails(setDoc(swipeRef(HOST, 'p_1', GUEST), swipe(GUEST)));
  await assertFails(setDoc(swipeRef('stranger'), swipe('stranger')));
  await assertFails(setDoc(swipeRef(GUEST, 'p_9'), swipe(GUEST, 'p_9')));
  await assertFails(setDoc(swipeRef(GUEST, 'p_1', GUEST, 1), swipe(GUEST, 'p_1', { deck: 1 })));
  await assertFails(setDoc(swipeRef(GUEST), swipe(GUEST, 'p_1', { liked: 'yes' })));
  await assertFails(setDoc(swipeRef(GUEST), swipe(GUEST, 'p_1', { extra: 1 })));
  await assertFails(
    setDoc(
      doc(as(HOST), `sessions/old/swipes/${HOST}_2_p_1`),
      swipe(HOST, 'p_1', { expiresAt: Timestamp.fromMillis(1000) }),
    ),
  );
});

test('a swipe can be undone until it has matched', async () => {
  await assertSucceeds(setDoc(swipeRef(HOST), swipe(HOST)));
  await assertFails(deleteDoc(swipeRef(GUEST, 'p_1', HOST)));
  await assertSucceeds(deleteDoc(swipeRef(HOST)));
  await assertSucceeds(setDoc(swipeRef(HOST), swipe(HOST, 'p_1', { liked: false })));
  await assertFails(deleteDoc(swipeRef(GUEST, 'p_2')));
});

test('members can finish and leave, and change nothing else', async () => {
  const me = doc(as(HOST), `sessions/s/members/${HOST}`);
  await assertSucceeds(updateDoc(me, { finishedDeck: 2 }));
  await assertSucceeds(updateDoc(me, { finishedDeck: 0 }));
  await assertSucceeds(updateDoc(me, { leftAt: serverTimestamp() }));
  await assertFails(updateDoc(me, { finishedDeck: 7 }));
  await assertFails(updateDoc(me, { name: 'x'.repeat(5000) }));
  await assertFails(updateDoc(doc(as(HOST), `sessions/s/members/${GUEST}`), { finishedDeck: 2 }));
  await assertFails(updateDoc(doc(as(HOST), 'sessions/s'), { deck: 3 }));
  await assertFails(setDoc(doc(as(HOST), 'sessions/s/matches/2_p_1'), { placeId: 'p_1' }));
});
