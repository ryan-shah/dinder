# Dinder: Design Document

> **This document is authoritative.** If implementation deviates from it, add a dated note to the
> deviation log. Tasks live in beads (`bd`), not here. Current status lives in
> `designs/PHASE_X_CURRENT_STATUS.md`; completed phases produce `designs/PHASE_X_HANDOFF.md`.

**Product in one line:** two people swipe the same deck of nearby restaurants and find out where
they both want to eat. Targets: web and Android first, iOS later.

## User flow

1. **Host or join.** The host creates a session and shares a code, link or QR. The guest joins.
   Each can add an optional first name; if it is blank, their partner sees "Them".
2. **Preferences (host only in v1).** Location (GPS or typed), radius, and optional cuisine, price
   and open-now filters.
3. **Swipe.** Both people get the same restaurants. Right is like, left is nope, and buttons do the
   same. Tapping a card shows more photos and details.
4. **Match.** When both like a place, both see "You matched!" and can keep swiping or view matches.
5. **Done.** Either person can finish at any time or reach the end of the deck, then sees all
   matches. The list keeps updating while the other person is still swiping.

**Not in v1:** guest preferences, groups of three or more, accounts, chat, reservations.

## Decisions

| Concern | Choice | Why |
|---|---|---|
| Framework | Flutter (web, Android, iOS) | Same as DejaPoo |
| State / routing | Riverpod, go_router | Same as DejaPoo |
| Backend | Firebase: Firestore, anonymous auth, Cloud Functions (TypeScript) | Live sync, keeps the Google key off clients, doesn't pause when idle |
| Restaurant data | Google Places API (New) | Yelp plans with photos start at $299/mo (checked 2027-01-01) |
| Deck source | Host's settings only | Simplest version that works; host/guest overlap is a later feature |
| Local database | None | Sessions are short-lived and live in Firestore |
| Visual direction | Two plates: cobalt `#1F35C7`, yellow `#FFD84D`, tomato `#F34E35`, navy ink `#0E1650`; Bowlby One + Figtree; photo on a round plate; playful, direct voice | Overlapping plates explain the app at a glance and suit an icon; the round crop evens out mixed-quality photos. Trade-off: less of each photo shows |
| First audience | Friends, by web link and APK | Store release is Phase 6 |

## Constraints

Prices and policies were re-checked against Google's own pages on 2027-01-01, in Phase 2. Photo
quality was sampled on 2027-01-02; see the log.

- **No food-photo filter.** Google's place photos mix food, interiors and storefronts. Cards must
  look good with any photo, and with none.
- **Photos are the main cost.** 1,000 free per month, then $7 per 1,000. A 20-card deck for two
  people uses 40 photos at one per card (about 25 free sessions a month), or 120 at three (about 8).
  Load one photo per card and fetch more only on tap.
- **Search** at the tier with rating, price and hours: 1,000 free per month, then $35 per 1,000.
- **Details by ID are billed per place.** Name, rating, price and hours together cost $20 per 1,000,
  with 1,000 free per month. Fetching a 20-card deck this way for the guest is 20 calls, so about 50
  free sessions a month, then $0.40 each. One repeat search returns up to 20 places in one call.
- **Daily quotas hold usage to the free tier.** Each is the monthly free amount divided by 31: 32 a
  day for search, details and photos. One full session needs about 40 photos, so raise the photo cap
  before real sessions in Phase 4.
- **Photo names can't be cached and can expire.** Get them from a fresh search or details call.
  Google doesn't say how long the returned image URL lasts.
- **Storage.** Coordinates may be kept for up to 30 days. Place IDs may be stored indefinitely. Names and reviews may not be copied and saved.
  Firestore stores place IDs only; details are fetched fresh.
- **Attribution.** Show Google Maps credit with place content, credit photo authors, and give access
  to the source photo on Google Maps. Every mockup and screen must include these.
- **The repo is public.** No API keys, service accounts or personal data in code, docs or issues.
  The Firebase web config is public by design; security rules do the protecting.

## Data model (planned)

```
sessions/{id}          code, hostUid, guestUid?, filters, placeIds[], status, expiresAt
  members/{uid}        displayName?, finishedAt?, leftAt?
  swipes/{uid_placeId} uid, placeId, liked
  matches/{placeId}    createdAt
```

**Functions**
- `createSession`, `joinSession`: joining enforces the two-person limit; both accept an optional
  `displayName`, trimmed and capped at 20 characters
- `buildDeck`: searches Places and saves the ordered place IDs
- `getCards`: fetches fresh details by ID, for the guest or a resumed session
- `getPhoto`: returns an image URL without exposing the API key
- swipe trigger: writes a match when both people like a place

**Rules:** only members can read a session, nobody can read their partner's swipes, and only
functions write matches.

**Invite links** use hash URLs (`/#/join/CODE`) because GitHub Pages can't serve deep paths.

## Phases

### Phase 0: Reset and product spec
New public repo with no old history, beads, workflow docs, this document.
**Exit:** a fresh clone has no old commits or keys, and `bd ready` shows the design work.

### Phase 1: UI design
**1a. Direction:** three distinct looks, each on Home, Swipe card and Match popup. None copies
Tinder's flame or pink gradient. Use invented restaurants and placeholder images.
**1b. Full set** in the chosen direction, light and dark, phone size plus one wide web layout:

| Step | Screens and states |
|---|---|
| Start | Home (Host / Join) |
| Host setup | Location, typed place, radius, cuisine, price, open now; permission denied |
| Connect | Host lobby with code, link and QR; guest code entry; bad, expired or full session |
| Swipe | Card, expanded details, like/nope feedback, undo, progress, Done; loading, no results, offline, partner left |
| Match | Popup: keep swiping or view matches |
| Finish | Waiting for partner, match list, no matches, directions link |

**Exit:** the owner approves the flow, and `designs/ui/` holds the screens plus a token sheet
(color, type, spacing, radii, motion) that maps to Flutter's `ColorScheme`.
**No feature code starts before this sign-off.**

### Phase 2: Scaffold and data check
`flutter create`; `lib/{data,domain,features,ui}`; theme from the approved tokens; go_router shell;
workflows ported from DejaPoo's latest `origin/main`; Firebase project with a budget alert and API
quota caps. A throwaway script samples about 20 real restaurants to check photo quality, missing
fields, cost per session and storage terms.
**Exit:** themed shell runs on web and Android, CI and PR previews are green, and the Places
findings are recorded here.

### Phase 3: Swipe flow on fake data
`SessionRepository` and `RestaurantRepository` interfaces in `domain/`, with in-memory fakes and a
simulated partner. Every approved screen built. Previews use `DEMO_MODE=true` and never call Google.
**Exit:** the whole flow is playable in a web preview, with widget tests for swipe, undo, match,
Done and no-match.

### Phase 4: Live backend
Functions, security rules and live sync, with emulator tests for rules, a third person joining, both
liking at the same moment, and duplicate swipes.
**Exit:** two real phones complete a session, the API key never appears in client traffic, and usage
matches the cost estimate.

### Phase 5: Polish and friends release
Reconnect and resume, session expiry, App Check, accessibility pass, icon and splash, signed APK.
iPhone users get the web app, because iOS builds need a Mac.
**Exit:** friends can use it from a web link or APK.

### Phase 6: Store release and extras
Name and trademark check, store listings, privacy policy, host/guest preference overlap, groups.
Scope to be set when it starts.

## Deviation log

2027-01-01: Original idea was a deck from the overlap of host and guest preferences. v1 uses the
host's settings only; the overlap moves to Phase 6. Owner decision.

2027-01-01: Owner picked the "Two plates" visual direction over "Guest check" and "Table for two"
(`dn-a5b.2`). Colors are starting values; final tokens come from `dn-a5b.7`.

2027-01-01: Added an optional first name when hosting or joining, so matches can say "You and Sam".
It is stored on the member document and removed when the session expires. Owner decision.

2027-01-01: Design tokens are final in `designs/ui/tokens.json` (`dn-a5b.7`). Tomato changed from
`#F0452B` to `#F34E35` so navy text on it passes WCAG AA (4.76 to 1, up from 4.48).

2027-01-01: Added two screens to the Phase 1 set: typing a place by choice, and partner left
(`dn-a5b.9`). "Leave session" sets `leftAt`. The partner-left screen shows only if they leave before
finishing the deck. Closing the app or losing signal is not leaving.

2027-01-01: Android builds are workflow artifacts, not public GitHub releases as in DejaPoo. Releases
and a fixed signing key come with the friends release in Phase 5. The Claude review workflows were
not ported, because this repo doesn't have their token. Publishing the main site keeps open PR
previews, which DejaPoo's version deletes (`dn-gs0.5`).

2027-01-02: Sampled 20 real restaurants from one US suburb (`dn-gs0.1`), using 1 search and 20 photo
calls as estimated. Every place had a rating, price, hours and 10 photos, and every first photo had
an author and was big enough for the plate. The round crop worked on all 20. One area is not proof
for everywhere, so keep the missing-photo and missing-field states.
- **First photos are mostly buildings:** 12 exteriors, 7 dining rooms or patios, 1 of people, and none
  mainly of food. Google doesn't label photos, so the app can't pick a food one. Cuisine must be easy
  to read on the card.
- **Names run long:** the median was 18 characters and the longest 54, which takes four lines on the
  card. Cards show at most two lines, then "..."; Details shows the full name.

2027-01-02: Choices made while building the swipe flow (`dn-j7f`), where the mockups were silent or
Phase 2 had changed the facts:
- **Cuisine comes first on the card and is filled in.** The mockups put it second, in the same style
  as the rest. Most real first photos don't show food.
- **Yellow stays the host for both people.** A guest's own plate is tomato, so their match screen
  shows the host on the left and "You" on the right.
- **Back button:** closes the top screen first, then asks before leaving the session.
- **Done with no matches and places left** shows "No matches yet", with Back to swiping and Leave.
- **After the last card,** a match offers only the match list, not "Keep swiping".
- **Wide screens** other than swiping use the phone layout in a centered 430 px column (`dn-j7f.2`).
- **Headings grow at most 10%** with the system text size. Otherwise words split on small phones.
- **The public site is the same demo as the previews** until Phase 4, because there is no backend yet.
  Home says the places are made up.

2027-01-02: Backend choices made while building Phase 4 (`dn-ehm`). Prices re-checked that day.
- **Cards come from repeating the deck's search** (`dn-ehm.1`), not from 20 detail calls. A session costs
  1 Text Search Pro call to build the deck (5,000 free a month, then $32 per 1,000), plus 1 Text Search
  Enterprise call per person (1,000 free, then $35). Detail calls are made only for places the repeat
  misses. Typing a place adds 1 Pro call. Photos are still the limit: about 40 a session.
- **Decks are numbered.** Each rebuild raises `deck` on the session, and swipes, matches and "finished"
  name the deck they belong to. Late writes for an old deck don't count, so nothing is deleted.
- **A trigger builds the deck** when a session turns to `building`, so nobody waits on the call. A deck
  built for settings that have since changed is thrown away.
- **Added `retryDeck`, and a `failed` status with a reason.** Daily and short rate limits have their own
  messages (`dn-ehm.2`). Nothing retries Google by itself.
- **The host's coordinates** are in `sessions/{id}/private/origin`, which no member can read.
- **Swiping, undo, finishing and leaving** are written straight to Firestore, so they work offline.
- **Sessions last 24 hours.** Every document has `expiresAt`, and Firestore's TTL deletes it after that.
- **Reloading the page resumes the session**, except that the last swipe can't be undone any more.
- **Places that close** are left out on each device; the saved deck doesn't change.
