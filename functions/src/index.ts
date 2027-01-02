import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { onDocumentCreated, onDocumentWritten } from 'firebase-functions/firestore';
import { type CallableRequest, HttpsError, onCall } from 'firebase-functions/https';
import { defineSecret } from 'firebase-functions/params';
import { setGlobalOptions } from 'firebase-functions';
import { Places } from './places.ts';
import * as sessions from './sessions.ts';

initializeApp();
setGlobalOptions({ region: 'us-central1', maxInstances: 5 });
const db = getFirestore();
const placesKey = defineSecret('GOOGLE_PLACES_API_KEY');
const usesPlaces = { secrets: [placesKey] };

const places = () =>
  new Places(
    placesKey.value(),
    // Lets local runs use a stand-in for Google. Ignored once deployed.
    process.env.FUNCTIONS_EMULATOR === 'true' ? process.env.PLACES_BASE_URL : undefined,
  );

function signedIn<T>(run: (uid: string, data: unknown) => Promise<T>) {
  return async (request: CallableRequest): Promise<T> => {
    if (!request.auth) throw new HttpsError('unauthenticated', 'signIn');
    try {
      return await run(request.auth.uid, request.data);
    } catch (e) {
      throw sessions.toHttpsError(e);
    }
  };
}

export const createSession = onCall(
  usesPlaces,
  signedIn((uid, data) => sessions.createSession(db, places(), uid, data)),
);
export const joinSession = onCall(signedIn((uid, data) => sessions.joinSession(db, uid, data)));
export const updateSettings = onCall(
  usesPlaces,
  signedIn((uid, data) => sessions.updateSettings(db, places(), uid, data)),
);
export const retryDeck = onCall(signedIn((uid, data) => sessions.retryDeck(db, uid, data)));
export const getCards = onCall(
  usesPlaces,
  signedIn((uid, data) => sessions.getCards(db, places(), uid, data)),
);
export const getPhoto = onCall(
  usesPlaces,
  signedIn(async (_uid, data) => ({
    uri: await places().photoUri(String((data as { name?: unknown } | null)?.name)),
  })),
);

export const buildDeck = onDocumentWritten(
  { document: 'sessions/{id}', ...usesPlaces },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (after?.status !== 'building' || before?.deck === after.deck) return;
    await sessions.buildDeck(db, places(), event.params.id, after.deck);
  },
);

export const recordMatch = onDocumentCreated('sessions/{id}/swipes/{swipe}', async (event) => {
  const swipe = event.data?.data();
  if (swipe?.liked !== true) return;
  await sessions.recordMatch(db, event.params.id, { deck: swipe.deck, placeId: swipe.placeId });
});
