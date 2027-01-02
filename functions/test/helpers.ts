import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import * as sessions from '../src/sessions.ts';
import type { Places } from '../src/places.ts';

export const HOST = 'host';
export const GUEST = 'guest';
export const settings = {
  typedPlace: null,
  radiusMiles: 1,
  cuisines: [],
  priceLevels: [],
  openNow: true,
};
export const here = { lat: 40, lng: -75 };

/** Each test file uses its own project, so files can share one emulator. */
export const database = (projectId: string) =>
  getFirestore(initializeApp({ projectId }, projectId));

/** What a rejected call tells the app. */
export const reason = (expected: string) => (e: any) => e.details?.reason === expected;

export function actions(db: FirebaseFirestore.Firestore, places: Places) {
  const ref = (id: string) => db.collection('sessions').doc(id);
  const read = async (id: string) => (await ref(id).get()).data() as sessions.SessionDoc;
  return {
    ref,
    read,
    async create(extra: object = {}) {
      const input = { settings, location: here, name: 'Alex', ...extra };
      const { sessionId } = await sessions.createSession(db, places, HOST, input);
      return { id: sessionId, code: (await read(sessionId)).code };
    },
    /** Builds the current deck, as the trigger would. */
    async build(id: string) {
      await sessions.buildDeck(db, places, id, (await read(id)).deck);
      return read(id);
    },
  };
}
