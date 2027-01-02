// A stand-in for Google Places with made-up restaurants, for tests and local runs.
import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';

/**
 * `state` can be changed while it runs:
 * - `fail`: { search | details | photo: [status, body] } makes that call fail
 * - `hide`: place IDs the search leaves out; `gone`: IDs that no longer exist
 * - `calls`: what was asked for, oldest first
 */
export async function startFakePlaces(port = 0) {
  const state = { fail: {}, hide: [], gone: [], calls: [] };
  const center = { latitude: 40, longitude: -75 };
  const names = ['Copper Fig', 'Halfmoon Noodles', 'Blue Door Pizza', 'Marigold', 'Salt & Ember'];
  const place = (n) => ({
    id: `fake-${n}`,
    location: { latitude: center.latitude + n * 0.002, longitude: center.longitude },
    businessStatus: 'OPERATIONAL',
    displayName: { text: `${names[n % names.length]} ${n + 1}` },
    primaryTypeDisplayName: { text: 'Thai Restaurant' },
    googleMapsUri: `https://maps.example/fake-${n}`,
    shortFormattedAddress: `${n + 1} Example St`,
    utcOffsetMinutes: -300,
    rating: 4.4,
    userRatingCount: 120,
    priceLevel: 'PRICE_LEVEL_MODERATE',
    currentOpeningHours: {
      openNow: true,
      weekdayDescriptions: Array(7).fill('Monday: 11:00 AM – 10:00 PM'),
    },
    photos: [
      { name: `places/fake-${n}/photos/one`, authorAttributions: [{ displayName: 'Dana R.' }] },
    ],
  });
  const all = Array.from({ length: 12 }, (_, n) => place(n));

  const server = createServer(async (req, res) => {
    let body = '';
    for await (const chunk of req) body += chunk;
    const kind = req.url.includes(':searchText')
      ? 'search'
      : req.url.includes('/media')
        ? 'photo'
        : 'details';
    const input = body ? JSON.parse(body) : null;
    state.calls.push({ kind, url: req.url, body: input, mask: req.headers['x-goog-fieldmask'] });
    const send = (status, answer) => {
      res.writeHead(status, { 'Content-Type': 'application/json' });
      res.end(typeof answer === 'string' ? answer : JSON.stringify(answer));
    };
    if (state.fail[kind]) return send(...state.fail[kind]);
    if (kind === 'photo') return send(200, { photoUri: 'https://photos.example/one.jpg' });
    if (kind === 'details') {
      const id = decodeURIComponent(req.url.split('/').pop());
      const found = all.find((p) => p.id === id && !state.gone.includes(id));
      return found ? send(200, found) : send(404, { error: { status: 'NOT_FOUND' } });
    }
    if (!input.locationRestriction) {
      return send(200, input.textQuery === 'nowhere' ? {} : { places: [{ location: center }] });
    }
    return send(200, {
      places: all.filter((p) => !state.hide.includes(p.id) && !state.gone.includes(p.id)),
    });
  });
  await new Promise((done) => server.listen(port, '127.0.0.1', done));
  return { state, url: `http://127.0.0.1:${server.address().port}`, stop: () => server.close() };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  console.log('Fake Places at', (await startFakePlaces(8099)).url);
}
