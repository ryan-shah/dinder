import { randomInt } from 'node:crypto';
import { type DocumentReference, type Firestore, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';
import { type Card, type Places, PlacesError, type Point, type Settings } from './places.ts';

export type Status = 'waiting' | 'building' | 'ready' | 'noPlaces' | 'failed';

export interface SessionDoc {
  code: string;
  hostUid: string;
  guestUid: string | null;
  settings: Settings;
  status: Status;
  /** Why the deck couldn't be built, when status is `failed`. */
  problem: string | null;
  /** Goes up each time the deck is rebuilt. Swipes and matches name the deck they belong to. */
  deck: number;
  placeIds: string[];
  expiresAt: Timestamp;
}

const SESSION_HOURS = 24;
const CODE_LENGTH = 6;
/** Leaves out 0, 1, I, L and O, which are easy to misread. */
const CODE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const MAX_NAME = 20;
const CUISINES = ['Noodles', 'Pizza', 'Mexican', 'Indian', 'Sushi', 'Burgers', 'Thai', 'Vegetarian'];

const fail = (code: 'not-found' | 'failed-precondition' | 'invalid-argument', reason: string) =>
  new HttpsError(code, reason, { reason });

/** Turns a Google failure into an error the app can explain. */
export function toHttpsError(e: unknown): HttpsError {
  if (e instanceof HttpsError) return e;
  const problem = e instanceof PlacesError ? e.problem : 'unavailable';
  console.error(e);
  const limited = problem === 'dailyLimit' || problem === 'busy';
  return new HttpsError(limited ? 'resource-exhausted' : 'unavailable', problem, {
    reason: problem,
  });
}

function cleanName(name: unknown): string | null {
  if (typeof name !== 'string') return null;
  return [...name.trim()].slice(0, MAX_NAME).join('').trim() || null;
}

function readSettings(raw: any): Settings {
  const typed = typeof raw?.typedPlace === 'string' ? raw.typedPlace.trim() : '';
  const list = (value: unknown, allowed: readonly unknown[]) =>
    Array.isArray(value) && value.every((v) => allowed.includes(v));
  if (
    !Number.isInteger(raw?.radiusMiles) ||
    raw.radiusMiles < 1 ||
    raw.radiusMiles > 15 ||
    !list(raw.cuisines, CUISINES) ||
    !list(raw.priceLevels, [1, 2, 3, 4]) ||
    typeof raw.openNow !== 'boolean' ||
    typed.length > 200
  ) {
    throw fail('invalid-argument', 'badSettings');
  }
  return {
    typedPlace: typed || null,
    radiusMiles: raw.radiusMiles,
    cuisines: [...new Set<string>(raw.cuisines)],
    priceLevels: [...new Set<number>(raw.priceLevels)],
    openNow: raw.openNow,
  };
}

async function findOrigin(places: Places, settings: Settings, raw: any): Promise<Point> {
  if (settings.typedPlace) {
    const origin = await places.locate(settings.typedPlace);
    if (!origin) throw fail('not-found', 'placeNotFound');
    return origin;
  }
  const { lat, lng } = raw?.location ?? {};
  if (!(Math.abs(lat) <= 90 && Math.abs(lng) <= 180)) throw fail('invalid-argument', 'badLocation');
  return { lat, lng };
}

const originOf = (session: DocumentReference) => session.collection('private').doc('origin');
const memberOf = (session: DocumentReference, uid: string) =>
  session.collection('members').doc(uid);

function newMember(name: unknown, expiresAt: Timestamp) {
  return { name: cleanName(name), finishedDeck: 0, leftAt: null, expiresAt };
}

/** Starting a deck only marks it. A trigger then builds it, so nobody waits on this call. */
function nextDeck(session: SessionDoc): Partial<SessionDoc> {
  return { status: 'building', problem: null, deck: session.deck + 1, placeIds: [] };
}

export async function createSession(db: Firestore, places: Places, uid: string, input: any) {
  const settings = readSettings(input?.settings);
  const origin = await findOrigin(places, settings, input);
  const expiresAt = Timestamp.fromMillis(Date.now() + SESSION_HOURS * 3_600_000);
  const ref = db.collection('sessions').doc();
  const session: SessionDoc = {
    code: await newCode(db),
    hostUid: uid,
    guestUid: null,
    settings,
    status: 'waiting',
    problem: null,
    deck: 0,
    placeIds: [],
    expiresAt,
  };
  await db
    .batch()
    .create(ref, session)
    .create(originOf(ref), { ...origin, expiresAt })
    .create(memberOf(ref, uid), newMember(input?.name, expiresAt))
    .commit();
  return { sessionId: ref.id };
}

async function newCode(db: Firestore): Promise<string> {
  for (;;) {
    const code = Array.from(
      { length: CODE_LENGTH },
      () => CODE_ALPHABET[randomInt(CODE_ALPHABET.length)],
    ).join('');
    const taken = await db.collection('sessions').where('code', '==', code).limit(1).get();
    if (taken.empty) return code;
  }
}

export async function joinSession(db: Firestore, uid: string, input: any) {
  const code = typeof input?.code === 'string' ? input.code.toUpperCase() : '';
  return db.runTransaction(async (tx) => {
    const found = await tx.get(db.collection('sessions').where('code', '==', code).limit(1));
    const doc = found.docs[0];
    if (!doc) throw fail('not-found', 'badCode');
    const session = doc.data() as SessionDoc;
    const host = await tx.get(memberOf(doc.ref, session.hostUid));
    if (session.expiresAt.toMillis() <= Date.now() || host.get('leftAt')) {
      throw fail('failed-precondition', 'expired');
    }
    // Opening the invite again just goes back in.
    if (uid === session.hostUid || uid === session.guestUid) return { sessionId: doc.id };
    if (session.guestUid) throw fail('failed-precondition', 'full');
    tx.update(doc.ref, { guestUid: uid, ...nextDeck(session) });
    tx.create(memberOf(doc.ref, uid), newMember(input?.name, session.expiresAt));
    return { sessionId: doc.id };
  });
}

/** Reads a session the caller belongs to. Outsiders can't tell it from one that doesn't exist. */
async function mySession(db: Firestore, uid: string, sessionId: unknown) {
  if (typeof sessionId !== 'string' || !/^\w+$/.test(sessionId)) throw fail('not-found', 'noSession');
  const ref = db.collection('sessions').doc(sessionId);
  const session = (await ref.get()).data() as SessionDoc | undefined;
  if (
    !session ||
    (uid !== session.hostUid && uid !== session.guestUid) ||
    session.expiresAt.toMillis() <= Date.now()
  ) {
    throw fail('not-found', 'noSession');
  }
  return { ref, session };
}

export async function updateSettings(db: Firestore, places: Places, uid: string, input: any) {
  const { ref, session } = await mySession(db, uid, input?.sessionId);
  if (uid !== session.hostUid) throw fail('failed-precondition', 'hostOnly');
  const settings = readSettings(input.settings);
  const sameTypedPlace =
    settings.typedPlace !== null && settings.typedPlace === session.settings.typedPlace;
  const origin = sameTypedPlace ? null : await findOrigin(places, settings, input);
  // The guest may be joining right now. Whichever lands second sees the other's change.
  await db.runTransaction(async (tx) => {
    const now = (await tx.get(ref)).data() as SessionDoc;
    tx.update(ref, { settings, ...(now.guestUid && nextDeck(now)) });
    tx.update(memberOf(ref, uid), { name: cleanName(input.name) });
    if (origin) tx.update(originOf(ref), { ...origin });
  });
  return {};
}

/** Either person can ask again after a deck couldn't be built. */
export async function retryDeck(db: Firestore, uid: string, input: any) {
  const { ref } = await mySession(db, uid, input?.sessionId);
  await db.runTransaction(async (tx) => {
    const now = (await tx.get(ref)).data() as SessionDoc;
    if (now.status === 'failed') tx.update(ref, nextDeck(now));
  });
  return {};
}

export async function buildDeck(db: Firestore, places: Places, sessionId: string, deck: number) {
  const ref = db.collection('sessions').doc(sessionId);
  const isCurrent = (s: SessionDoc | undefined): s is SessionDoc =>
    s?.status === 'building' && s.deck === deck;
  const [session, origin] = await db.runTransaction(
    async (tx) => {
      const [s, o] = await tx.getAll(ref, originOf(ref));
      return [s.data() as SessionDoc | undefined, o.data() as Point | undefined];
    },
    { readOnly: true },
  );
  // Triggers can arrive twice or late, and a search costs money.
  if (!isCurrent(session) || !origin) return;

  let result: Partial<SessionDoc>;
  try {
    const placeIds = await places.deck(origin, session.settings);
    result = { placeIds, status: placeIds.length ? 'ready' : 'noPlaces' };
  } catch (e) {
    result = { status: 'failed', problem: toHttpsError(e).message };
  }
  await db.runTransaction(async (tx) => {
    // If the host changed the settings meanwhile, another build is on its way.
    if (isCurrent((await tx.get(ref)).data() as SessionDoc | undefined)) tx.update(ref, result);
  });
}

export async function getCards(
  db: Firestore,
  places: Places,
  uid: string,
  input: any,
): Promise<{ cards: Card[] }> {
  const { ref, session } = await mySession(db, uid, input?.sessionId);
  if (session.status !== 'ready') return { cards: [] };
  const origin = (await originOf(ref).get()).data() as Point;
  return { cards: await places.cards(session.placeIds, origin, session.settings) };
}

export const swipeId = (uid: string, deck: number, placeId: string) => `${uid}_${deck}_${placeId}`;

/** Runs after every swipe. When both swipe at once, the later run sees both. */
export async function recordMatch(
  db: Firestore,
  sessionId: string,
  swipe: { deck: number; placeId: string },
) {
  const ref = db.collection('sessions').doc(sessionId);
  const { deck, placeId } = swipe;
  await db.runTransaction(async (tx) => {
    const session = (await tx.get(ref)).data() as SessionDoc | undefined;
    if (!session?.guestUid || session.deck !== deck) return;
    const match = ref.collection('matches').doc(`${deck}_${placeId}`);
    const [host, guest, existing] = await tx.getAll(
      ref.collection('swipes').doc(swipeId(session.hostUid, deck, placeId)),
      ref.collection('swipes').doc(swipeId(session.guestUid, deck, placeId)),
      match,
    );
    if (existing.exists || host.get('liked') !== true || guest.get('liked') !== true) return;
    tx.create(match, { deck, placeId, createdAt: Timestamp.now(), expiresAt: session.expiresAt });
  });
}
