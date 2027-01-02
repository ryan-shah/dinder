import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';
import { Timestamp } from 'firebase-admin/firestore';
import { Places } from '../src/places.ts';
import * as sessions from '../src/sessions.ts';
import { startFakePlaces } from '../tool/fake_places.mjs';
import { actions, database, GUEST, here, HOST, reason, settings } from './helpers.ts';

const db = database('demo-sessions');
let google: Awaited<ReturnType<typeof startFakePlaces>>;
let places: Places;
let act: ReturnType<typeof actions>;
before(async () => {
  google = await startFakePlaces();
  places = new Places('secret-key', google.url);
  act = actions(db, places);
});
after(() => google.stop());
beforeEach(() => Object.assign(google.state, { fail: {}, hide: [], gone: [], calls: [] }));

const join = (code: string, uid = GUEST) => sessions.joinSession(db, uid, { code, name: ' Sam ' });
const change = (id: string, extra: object = {}) =>
  sessions.updateSettings(db, places, HOST, { sessionId: id, settings, location: here, ...extra });

test('from creating to a deck, with coordinates kept apart', async () => {
  const { id, code } = await act.create();
  assert.match(code, /^[A-HJKMNP-Z2-9]{6}$/);
  assert.equal((await act.read(id)).status, 'waiting');
  assert.ok(!JSON.stringify(await act.read(id)).includes('"lat"'));

  await join(code.toLowerCase());
  assert.equal((await act.read(id)).status, 'building');
  assert.equal((await act.ref(id).collection('members').doc(GUEST).get()).get('name'), 'Sam');

  const built = await act.build(id);
  assert.equal(built.status, 'ready');
  assert.equal(built.placeIds.length, 8);
  const { cards } = await sessions.getCards(db, places, GUEST, { sessionId: id });
  assert.equal(cards.length, 8);
  assert.ok(!JSON.stringify(cards).includes('secret-key'));
});

test('bad, expired and full codes', async () => {
  await assert.rejects(join('NOPE22'), reason('badCode'));

  const full = await act.create();
  await join(full.code);
  await assert.rejects(join(full.code, 'third'), reason('full'));
  // The two who are in can open the invite again.
  assert.equal((await join(full.code)).sessionId, full.id);
  assert.equal((await join(full.code, HOST)).sessionId, full.id);

  const old = await act.create();
  await act.ref(old.id).update({ expiresAt: Timestamp.fromMillis(Date.now() - 1000) });
  await assert.rejects(join(old.code), reason('expired'));

  const left = await act.create();
  await act.ref(left.id).collection('members').doc(HOST).update({ leftAt: Timestamp.now() });
  await assert.rejects(join(left.code), reason('expired'));
});

test('when several people join at once, one gets in', async () => {
  const { id, code } = await act.create();
  const results = await Promise.allSettled(['a', 'b', 'c'].map((uid) => join(code, uid)));
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  for (const r of results) if (r.status === 'rejected') assert.ok(reason('full')(r.reason));
  assert.equal((await act.ref(id).collection('members').get()).size, 2);
});

test('saving settings while the guest joins ends with the new settings', async () => {
  const { id, code } = await act.create();
  await Promise.all([join(code), change(id, { settings: { ...settings, radiusMiles: 2 } })]);
  const built = await act.build(id);
  assert.equal(built.settings.radiusMiles, 2);
  assert.equal(built.placeIds.length, 12);
});

test('a deck built for old settings is thrown away', async () => {
  const { id, code } = await act.create();
  await join(code);
  const stale = sessions.buildDeck(db, places, id, 1);
  await change(id, { settings: { ...settings, radiusMiles: 2 } });
  await stale;
  assert.equal((await act.read(id)).deck, 2);
  assert.equal((await act.build(id)).placeIds.length, 12);

  google.state.calls = [];
  await sessions.buildDeck(db, places, id, 2);
  assert.equal(google.state.calls.length, 0, 'a repeated trigger must not search again');
});

test('a typed place is looked up once, and an unknown one is refused', async () => {
  const typed = { ...settings, typedPlace: 'Springfield' };
  const { id } = await act.create({ settings: typed, location: null });
  assert.equal(google.state.calls.length, 1);
  await change(id, { settings: { ...typed, radiusMiles: 3 }, location: null });
  assert.equal(google.state.calls.length, 1);
  await assert.rejects(
    act.create({ settings: { ...settings, typedPlace: 'nowhere' } }),
    reason('placeNotFound'),
  );
});

test('a rate limit while building is recorded for both, and can be retried', async () => {
  const { id, code } = await act.create();
  await join(code);
  (google.state.fail as any).search = [429, 'Requests per day'];
  const failed = await act.build(id);
  assert.deepEqual([failed.status, failed.problem], ['failed', 'dailyLimit']);

  google.state.fail = {};
  await sessions.retryDeck(db, GUEST, { sessionId: id });
  const built = await act.build(id);
  assert.deepEqual([built.status, built.problem, built.deck], ['ready', null, 2]);
  await sessions.retryDeck(db, GUEST, { sessionId: id });
  assert.equal((await act.read(id)).deck, 2, 'a working deck is left alone');
});

test('a rate limit while loading cards reaches the app as one', async () => {
  const { id, code } = await act.create();
  await join(code);
  await act.build(id);
  (google.state.fail as any).search = [429, 'Requests per day'];
  const error = await sessions.getCards(db, places, HOST, { sessionId: id }).catch(sessions.toHttpsError);
  assert.ok(error instanceof Error);
  assert.equal(error.code, 'resource-exhausted');
  assert.ok(reason('dailyLimit')(error));
});

test('outsiders and guests can’t do what isn’t theirs', async () => {
  const { id, code } = await act.create();
  await join(code);
  await assert.rejects(sessions.getCards(db, places, 'x', { sessionId: id }), reason('noSession'));
  await assert.rejects(sessions.retryDeck(db, 'x', { sessionId: id }), reason('noSession'));
  await assert.rejects(
    sessions.updateSettings(db, places, GUEST, { sessionId: id, settings, location: here }),
    reason('hostOnly'),
  );
  await assert.rejects(act.create({ settings: { ...settings, radiusMiles: 99 } }), reason('badSettings'));
  await assert.rejects(act.create({ location: null }), reason('badLocation'));
});

test('both liking at the same moment makes exactly one match', async () => {
  const { id, code } = await act.create();
  await join(code);
  const { placeIds } = await act.build(id);
  const swipe = async (uid: string, placeId: string, liked: boolean) => {
    const doc = { uid, deck: 1, placeId, liked };
    await act.ref(id).collection('swipes').doc(sessions.swipeId(uid, 1, placeId)).set(doc);
    // Triggers can be delivered twice.
    await Promise.all([1, 2].map(() => sessions.recordMatch(db, id, doc)));
  };
  await Promise.all(
    placeIds.slice(0, 5).flatMap((p) => [swipe(HOST, p, true), swipe(GUEST, p, true)]),
  );
  await Promise.all([swipe(HOST, placeIds[5], true), swipe(GUEST, placeIds[5], false)]);
  const matches = await act.ref(id).collection('matches').get();
  assert.deepEqual(matches.docs.map((m) => m.get('placeId')).sort(), placeIds.slice(0, 5).sort());
});
