// A second player for local runs: joins with a code and likes every place.
//   node tool/guest.mjs CODE
import { initializeApp } from 'firebase/app';
import { connectAuthEmulator, getAuth, signInAnonymously } from 'firebase/auth';
import { collection, connectFirestoreEmulator, doc, getFirestore, onSnapshot, setDoc, updateDoc } from 'firebase/firestore';
import { connectFunctionsEmulator, getFunctions, httpsCallable } from 'firebase/functions';

const app = initializeApp({ projectId: 'demo-dinder', apiKey: 'demo' });
const auth = getAuth(app);
connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
const db = getFirestore(app);
connectFirestoreEmulator(db, '127.0.0.1', 8080);
const functions = getFunctions(app);
connectFunctionsEmulator(functions, '127.0.0.1', 5001);

const { uid } = (await signInAnonymously(auth)).user;
const joined = await httpsCallable(functions, 'joinSession')({ code: process.argv[2], name: 'Sam' });
const { sessionId } = joined.data;
const ref = doc(db, 'sessions', sessionId);
console.log('Joined', sessionId);

const session = await new Promise((done) =>
  onSnapshot(ref, (s) => {
    console.log('status:', s.get('status'));
    if (['ready', 'failed', 'noPlaces'].includes(s.get('status'))) done(s.data());
  }),
);
const cards = await httpsCallable(functions, 'getCards')({ sessionId });
console.log('cards:', cards.data.cards.map((c) => c.name).join(', '));
onSnapshot(collection(ref, 'matches'), (m) => console.log('matches:', m.size));
for (const placeId of session.placeIds) {
  await setDoc(doc(ref, 'swipes', `${uid}_${session.deck}_${placeId}`), {
    uid,
    deck: session.deck,
    placeId,
    liked: true,
    expiresAt: session.expiresAt,
  });
}
await updateDoc(doc(ref, 'members', uid), { finishedDeck: session.deck });
console.log('Swiped everything');
setTimeout(() => process.exit(), 60_000);
