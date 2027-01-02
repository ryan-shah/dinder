# Phase 4 Current Status

**Phase:** 4: Live backend (bd epic: `dn-ehm`)
**Last updated:** 2027-01-02

## Done (with verification evidence)
- `dn-ehm.1` to `dn-ehm.6`: functions, rules, decks, cards, photos, rate-limit screens. 21 backend
  tests pass in the emulator, including several people joining at once and both liking at once.
- `dn-ehm.7`: live repositories. Played in Chrome against the emulators with a scripted guest: unknown
  place refused, lobby, deck, nope, undo, reload, match.

## In progress
- `dn-ehm.8` Deploy, and play on two real phones. Blocked on the owner (below).

## Next steps
1. Owner: `firebase login`, and say which Firebase project to use. Functions need the Blaze plan.
2. Check the Firestore region. If it isn't `nam5` or `us-central1`, change `region` in
   `functions/src/index.ts` to match. Turn on Anonymous sign-in.
3. Owner: `firebase functions:secrets:set GOOGLE_PLACES_API_KEY` (never paste the key in chat).
4. Register a web and an Android app (`com.dinder.dinder`), and put their config in
   `lib/data/live/firebase_options.dart`, which throws until then.
5. `firebase deploy --only firestore,functions`.
6. Owner: raise the photo quota from 32 a day. One session needs about 40.
7. Play on two real phones. Check that client traffic never has the Places key, and compare usage with
   the cost estimate in `DESIGN.md`.

## Known issues & gotchas
- **Don't merge to `main` before step 5.** The public site builds without `DEMO_MODE`, so it would
  fail to start.
- Not tried yet: real Google answers, real photos in a browser, GPS, Android, going offline live.
- Two tabs in one browser share a user, so the second one rejoins as the host. Use another browser.
- Anyone can call the functions, so they could use up the daily quotas. App Check is in Phase 5.

## Decisions made this phase
- See the 2027-01-02 `dn-ehm` entry in the `DESIGN.md` log.
