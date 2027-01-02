// Every call to Google goes through here. Nothing retries: each call is billed or uses up quota.

/** What the host asked for. Empty lists mean anything goes. */
export interface Settings {
  typedPlace: string | null;
  radiusMiles: number;
  cuisines: string[];
  priceLevels: number[];
  openNow: boolean;
}

export interface Point {
  lat: number;
  lng: number;
}

/** A card as the app receives it. Names and hours may not be stored, so this is never saved. */
export interface Card {
  id: string;
  name: string;
  mapsUri: string;
  directionsUri: string;
  cuisine: string | null;
  rating: number | null;
  ratingCount: number | null;
  priceLevel: number | null;
  distanceMiles: number | null;
  openStatus: string | null;
  todayHours: string | null;
  address: string | null;
  photos: { id: string; author: string; sourceUri: string }[];
}

/** `dailyLimit` and `busy` both mean Google rate-limited us. Only `busy` clears within minutes. */
export type PlacesProblem = 'dailyLimit' | 'busy' | 'unavailable' | 'notFound';

export class PlacesError extends Error {
  readonly problem: PlacesProblem;
  constructor(problem: PlacesProblem, detail: string) {
    super(`Places: ${problem} (${detail})`);
    this.problem = problem;
  }
}

/** Google reports a used-up quota as 429, or as 403 for photos. A plain 403 is a key problem. */
export function classify(status: number, body: string): PlacesProblem {
  if (status === 404) return 'notFound';
  const limited =
    status === 429 || (status === 403 && /quota|RESOURCE_EXHAUSTED|rate.?limit/i.test(body));
  if (!limited) return 'unavailable';
  // Our own caps are daily, so assume that unless Google says otherwise.
  return /per ?minute|\/min\b/i.test(body) ? 'busy' : 'dailyLimit';
}

interface GooglePlace {
  id: string;
  location?: { latitude: number; longitude: number };
  businessStatus?: string;
  displayName?: { text: string };
  primaryTypeDisplayName?: { text: string };
  googleMapsUri?: string;
  shortFormattedAddress?: string;
  utcOffsetMinutes?: number;
  rating?: number;
  userRatingCount?: number;
  priceLevel?: string;
  currentOpeningHours?: {
    openNow?: boolean;
    nextOpenTime?: string;
    nextCloseTime?: string;
    weekdayDescriptions?: string[];
  };
  photos?: {
    name: string;
    googleMapsUri?: string;
    authorAttributions?: { displayName?: string }[];
  }[];
}

const PRICES = [
  'PRICE_LEVEL_INEXPENSIVE',
  'PRICE_LEVEL_MODERATE',
  'PRICE_LEVEL_EXPENSIVE',
  'PRICE_LEVEL_VERY_EXPENSIVE',
];

// Billing follows the most expensive field asked for. These two are Pro: 5,000 free a month.
const DECK_FIELDS = ['id', 'location', 'businessStatus'];
// Rating, price and hours make this Enterprise: 1,000 free a month.
const CARD_FIELDS = [
  ...DECK_FIELDS,
  'displayName',
  'primaryTypeDisplayName',
  'googleMapsUri',
  'shortFormattedAddress',
  'utcOffsetMinutes',
  'rating',
  'userRatingCount',
  'priceLevel',
  'currentOpeningHours',
  'photos',
];
const PHOTO_NAME = /^places\/[\w-]+\/photos\/[\w-]+$/;
const TIMEOUT_MS = 10_000;
const MILES_PER_DEGREE = 69;

export class Places {
  private readonly key: string;
  private readonly baseUrl: string;

  constructor(key: string, baseUrl = 'https://places.googleapis.com') {
    this.key = key;
    this.baseUrl = baseUrl;
  }

  /** Where a typed place is, or null if Google doesn't know it. */
  async locate(text: string): Promise<Point | null> {
    const found = await this.textSearch({ textQuery: text, pageSize: 1 }, ['location']);
    const at = found[0]?.location;
    return at ? { lat: at.latitude, lng: at.longitude } : null;
  }

  /** The deck's place IDs, in order. */
  async deck(origin: Point, settings: Settings): Promise<string[]> {
    const found = await this.textSearch(searchBody(origin, settings), DECK_FIELDS);
    return found
      .filter((p) => isOpenBusiness(p))
      // The search area is a square, so its corners are too far away.
      .filter((p) => p.location && milesBetween(origin, p.location) <= settings.radiusMiles)
      .map((p) => p.id);
  }

  /**
   * Fresh details for a deck. Repeating the deck's search costs one call, where asking for 20 places
   * by ID costs 20. Only places the search no longer returns are asked for by ID. Places that have
   * closed are left out.
   */
  async cards(placeIds: string[], origin: Point, settings: Settings): Promise<Card[]> {
    const found = new Map<string, GooglePlace>();
    for (const p of await this.textSearch(searchBody(origin, settings), CARD_FIELDS)) {
      found.set(p.id, p);
    }
    const missing = placeIds.filter((id) => !found.has(id));
    const fetched = await Promise.allSettled(missing.map((id) => this.details(id)));
    let failure: unknown;
    for (const result of fetched) {
      if (result.status === 'fulfilled') {
        found.set(result.value.id, result.value);
      } else if (!(result.reason instanceof PlacesError && result.reason.problem === 'notFound')) {
        failure = result.reason;
      }
    }
    const cards = placeIds
      .map((id) => found.get(id))
      .filter((p) => p !== undefined)
      .filter(isOpenBusiness)
      .map((p) => toCard(p, origin, new Date()));
    // A few missing places beat no deck at all.
    if (failure && cards.length === 0) throw failure;
    if (failure) console.warn('Some cards were left out:', String(failure));
    return cards;
  }

  /** Where to load a photo from. Billed per call. */
  async photoUri(name: string): Promise<string> {
    if (!PHOTO_NAME.test(name)) throw new PlacesError('notFound', 'bad photo name');
    const answer = await this.call(`/v1/${name}/media?maxWidthPx=1000&skipHttpRedirect=true`);
    return (answer as { photoUri: string }).photoUri;
  }

  private async details(id: string): Promise<GooglePlace> {
    const place = (await this.call(`/v1/places/${encodeURIComponent(id)}`, {
      headers: { 'X-Goog-FieldMask': CARD_FIELDS.join(',') },
    })) as GooglePlace;
    // Google can answer with a place's newer ID. The deck still uses the old one.
    return { ...place, id };
  }

  private async textSearch(body: object, fields: string[]): Promise<GooglePlace[]> {
    const answer = await this.call('/v1/places:searchText', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-FieldMask': fields.map((f) => `places.${f}`).join(','),
      },
      body: JSON.stringify(body),
    });
    return (answer as { places?: GooglePlace[] }).places ?? [];
  }

  private async call(path: string, init: RequestInit = {}): Promise<unknown> {
    let status: number;
    let text: string;
    try {
      const response = await fetch(this.baseUrl + path, {
        ...init,
        headers: { ...init.headers, 'X-Goog-Api-Key': this.key },
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      status = response.status;
      text = await response.text();
    } catch (e) {
      throw new PlacesError('unavailable', e instanceof Error ? e.name : 'network');
    }
    if (status !== 200) throw new PlacesError(classify(status, text), `HTTP ${status}`);
    return JSON.parse(text);
  }
}

function searchBody(origin: Point, s: Settings): object {
  const dLat = s.radiusMiles / MILES_PER_DEGREE;
  const dLng = dLat / Math.max(Math.cos((origin.lat * Math.PI) / 180), 0.01);
  return {
    textQuery: s.cuisines.length ? `${s.cuisines.join(' or ')} restaurants` : 'restaurants',
    includedType: 'restaurant',
    strictTypeFiltering: true,
    pageSize: 20,
    openNow: s.openNow,
    ...(s.priceLevels.length && { priceLevels: s.priceLevels.map((l) => PRICES[l - 1]) }),
    locationRestriction: {
      rectangle: {
        low: { latitude: origin.lat - dLat, longitude: origin.lng - dLng },
        high: { latitude: origin.lat + dLat, longitude: origin.lng + dLng },
      },
    },
  };
}

function isOpenBusiness(p: GooglePlace): boolean {
  return (p.businessStatus ?? 'OPERATIONAL') === 'OPERATIONAL';
}

function milesBetween(a: Point, b: { latitude: number; longitude: number }): number {
  const rad = Math.PI / 180;
  const h =
    Math.sin(((b.latitude - a.lat) * rad) / 2) ** 2 +
    Math.cos(a.lat * rad) *
      Math.cos(b.latitude * rad) *
      Math.sin(((b.longitude - a.lng) * rad) / 2) ** 2;
  return 2 * 3958.8 * Math.asin(Math.sqrt(h));
}

export function toCard(p: GooglePlace, origin: Point, now: Date): Card {
  const name = p.displayName?.text ?? 'Unnamed place';
  const mapsUri = p.googleMapsUri ?? `https://www.google.com/maps/place/?q=place_id:${p.id}`;
  const directions = new URLSearchParams({
    api: '1',
    destination: name,
    destination_place_id: p.id,
  });
  const price = PRICES.indexOf(p.priceLevel ?? '') + 1;
  return {
    id: p.id,
    name,
    mapsUri,
    directionsUri: `https://www.google.com/maps/dir/?${directions}`,
    cuisine: p.primaryTypeDisplayName?.text.replace(/ restaurant$/i, '') ?? null,
    rating: p.rating ?? null,
    ratingCount: p.userRatingCount ?? null,
    priceLevel: price || null,
    distanceMiles: p.location ? milesBetween(origin, p.location) : null,
    ...hours(p, now),
    address: p.shortFormattedAddress ?? null,
    photos: (p.photos ?? []).map((photo) => ({
      id: photo.name,
      author: photo.authorAttributions?.[0]?.displayName ?? 'Google Maps',
      sourceUri: photo.googleMapsUri ?? mapsUri,
    })),
  };
}

function hours(p: GooglePlace, now: Date): Pick<Card, 'openStatus' | 'todayHours'> {
  const h = p.currentOpeningHours;
  if (!h) return { openStatus: null, todayHours: null };
  // Shifted so the UTC getters read as the place's own clock.
  const local = (t: Date) => new Date(t.getTime() + (p.utcOffsetMinutes ?? 0) * 60_000);
  const clock = (iso: string) => {
    const t = local(new Date(iso));
    const minutes = t.getUTCMinutes();
    return `${t.getUTCHours() % 12 || 12}${minutes ? `:${String(minutes).padStart(2, '0')}` : ''} ${t.getUTCHours() < 12 ? 'AM' : 'PM'}`;
  };
  const isSoon = (iso: string) => Date.parse(iso) - now.getTime() < 24 * 3_600_000;

  let openStatus: string | null = null;
  if (p.utcOffsetMinutes !== undefined && h.openNow && h.nextCloseTime && isSoon(h.nextCloseTime)) {
    openStatus = `Open until ${clock(h.nextCloseTime)}`;
  } else if (h.openNow) {
    openStatus = 'Open now';
  } else if (p.utcOffsetMinutes !== undefined && h.nextOpenTime && isSoon(h.nextOpenTime)) {
    openStatus = `Opens at ${clock(h.nextOpenTime)}`;
  } else if (h.openNow === false) {
    openStatus = 'Closed now';
  }
  // Google lists Monday first: "Monday: 11:00 AM – 10:00 PM".
  const today = h.weekdayDescriptions?.[(local(now).getUTCDay() + 6) % 7];
  const todayHours =
    today
      ?.replace(/^[^:]+:\s*/, '')
      .replace(/:00/g, '')
      .replace(/\s*–\s*/g, ' to ')
      .replace(/\s+/g, ' ') ?? null;
  return { openStatus, todayHours };
}
