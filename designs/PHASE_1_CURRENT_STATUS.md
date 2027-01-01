# Phase 1 Current Status

**Phase:** 1: UI design (bd epic: `dn-a5b`)
**Last updated:** 2027-01-01

## Done
- Phase 0 (`dn-7be`): new public repo, beads, workflow docs, `designs/DESIGN.md`.
- The 2020 prototype is in the private GitHub repo `dinder-legacy`. Its exposed Google key was
  revoked by the owner.
- `dn-a5b.1`: three visual directions, each on Home, Swipe card and Match popup, plus a no-photo card.
  Canvas (private to the owner): https://claude.ai/artifact/SfrpdZomHPtvorPFxDe9HR
  - **Guest check:** cherry red and order-pad green; Alfa Slab One + Courier Prime; paper-check card.
  - **Two plates:** cobalt, yellow, tomato; Bowlby One + Figtree; round plate photo.
  - **Table for two:** plum, celadon, apricot; Young Serif + Instrument Sans; full-width photo.
- `dn-a5b.3`: start, host setup and connect screens, light and dark, on the canvas page "Start and
  connect" (18 artboards). Not yet reviewed by the owner.
- `dn-a5b.4`: swipe and match screens, light and dark, on the canvas page "Swipe and match"
  (24 artboards). Optional name fields added to host setup and guest join. Not yet reviewed.

## In progress
- Nothing mid-change.

## Next steps
1. Apply any owner feedback on the two screen pages.
2. Claim `dn-a5b.5` (finish screens). Add a canvas page for it, light and dark. Link the "Done"
   buttons and "See all 3 matches" to it. Then `dn-a5b.6`.
3. Tokens `dn-a5b.7`; sign-off `dn-a5b.8`.

## Known issues & gotchas
- Cards must work with poor or missing photos, and must show Google Maps and photo-author credit.
- The owner may edit the canvas. Read the live `project/canvas.json` before changing it.
- No feature code before `dn-a5b.8` closes.

## Decisions made this phase
- Visual direction is Two plates (`dn-a5b.2`). Reasons are in the `DESIGN.md` decisions table.
- Yellow marks the host and tomato marks the guest. Cobalt is the shared ground.
- Dark theme: ground `#0A1038`, panels `#18225C`, yellow for primary buttons and selected controls.
- Swiping starts by itself once the guest joins; there is no host "Start" button.
- Session codes are 6 letters and numbers. Radius runs 1 to 15 mi, default 2.
- Names are optional, 20 characters at most, and fall back to "Them".
- Undo takes back the last swipe only, and not one that already made a match.
- Offline, people can keep swiping loaded cards; swipes are sent on reconnect.
- No results: only the host can change settings. The guest waits or leaves.
- Expanded details leave out reviews, which may not be saved and could raise the Places cost tier.
