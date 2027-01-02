import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';
import { classify, Places, toCard } from '../src/places.ts';
import { startFakePlaces } from '../tool/fake_places.mjs';
import { here, settings } from './helpers.ts';

let google: Awaited<ReturnType<typeof startFakePlaces>>;
let places: Places;
before(async () => {
  google = await startFakePlaces();
  places = new Places('secret-key', google.url);
});
after(() => google.stop());
beforeEach(() => Object.assign(google.state, { fail: {}, hide: [], gone: [], calls: [] }));

const kinds = () => google.state.calls.map((c: any) => c.kind);
const problem = (expected: string) => (e: any) => e.problem === expected;

test('the deck search asks for cheap fields and drops places past the radius', async () => {
  const ids = await places.deck(here, { ...settings, cuisines: ['Thai', 'Pizza'], priceLevels: [1, 2] });
  // Fakes are 0.138 miles apart, so 0 to 7 are within a mile.
  assert.deepEqual(ids, Array.from({ length: 8 }, (_, n) => `fake-${n}`));
  const [call] = google.state.calls as any[];
  assert.equal(call.mask, 'places.id,places.location,places.businessStatus');
  assert.equal(call.body.textQuery, 'Thai or Pizza restaurants');
  assert.deepEqual(call.body.priceLevels, ['PRICE_LEVEL_INEXPENSIVE', 'PRICE_LEVEL_MODERATE']);
});

test('cards cost one search, plus one call for each place it misses', async () => {
  const ids = ['fake-2', 'fake-0', 'fake-1'];
  assert.deepEqual((await places.cards(ids, here, settings)).map((c) => c.id), ids);
  assert.deepEqual(kinds(), ['search']);

  google.state.calls = [];
  google.state.hide = ['fake-1'] as never[];
  google.state.gone = ['fake-0'] as never[];
  const cards = await places.cards(ids, here, settings);
  assert.deepEqual(cards.map((c) => c.id), ['fake-2', 'fake-1']);
  assert.deepEqual(kinds(), ['search', 'details', 'details']);
});

test('rate limits are told apart from other failures, and never retried', async () => {
  const daily = '{"error":{"status":"RESOURCE_EXHAUSTED","message":"limit Requests per day"}}';
  const minute = '{"error":{"status":"RESOURCE_EXHAUSTED","message":"limit Requests per minute"}}';
  Object.assign(google.state.fail, { search: [429, daily], photo: [403, 'Quota exceeded'] });
  await assert.rejects(places.deck(here, settings), problem('dailyLimit'));
  await assert.rejects(places.cards(['fake-1'], here, settings), problem('dailyLimit'));
  await assert.rejects(places.photoUri('places/a/photos/b'), problem('dailyLimit'));
  assert.equal(google.state.calls.length, 3);

  assert.equal(classify(429, minute), 'busy');
  assert.equal(classify(403, 'API key not valid'), 'unavailable');
  assert.equal(classify(500, ''), 'unavailable');
});

test('a rate limit on details fails only when there is nothing to show', async () => {
  (google.state.fail as any).details = [429, 'per day'];
  google.state.hide = ['fake-1'] as never[];
  const cards = await places.cards(['fake-0', 'fake-1'], here, settings);
  assert.deepEqual(cards.map((c) => c.id), ['fake-0']);
  await assert.rejects(places.cards(['fake-1'], here, settings), problem('dailyLimit'));
});

test('photos return only an address, and odd names never reach Google', async () => {
  assert.equal(await places.photoUri('places/a/photos/b'), 'https://photos.example/one.jpg');
  google.state.calls = [];
  await assert.rejects(places.photoUri('places/a/photos/b/../../c'), problem('notFound'));
  assert.equal(google.state.calls.length, 0);
});

test('hours read in the place’s own time', () => {
  // Monday 6 PM in New York.
  const now = new Date('2027-01-04T23:00:00Z');
  const place = {
    id: 'a',
    utcOffsetMinutes: -300,
    primaryTypeDisplayName: { text: 'Thai Restaurant' },
    currentOpeningHours: {
      openNow: true,
      nextCloseTime: '2027-01-05T03:30:00Z',
      weekdayDescriptions: ['Monday: 11:00 AM – 10:30 PM', 'Tuesday: Closed'],
    },
  };
  const card = toCard(place, here, now);
  assert.equal(card.openStatus, 'Open until 10:30 PM');
  assert.equal(card.todayHours, '11 AM to 10:30 PM');
  assert.equal(card.cuisine, 'Thai');

  const closed = { openNow: false, nextOpenTime: '2027-01-05T16:00:00Z' };
  assert.equal(toCard({ ...place, currentOpeningHours: closed }, here, now).openStatus, 'Opens at 11 AM');
  assert.equal(toCard({ id: 'b' }, here, now).openStatus, null);
});
