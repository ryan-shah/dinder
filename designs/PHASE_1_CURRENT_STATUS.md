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

## In progress
- Nothing mid-change.

## Next steps
1. Apply any owner feedback on the start and connect screens.
2. Claim `dn-a5b.4` (swipe and match). Add a canvas page for it, in Two plates, light and dark,
   starting from the `Plates*` artboards. Then `dn-a5b.5` and `dn-a5b.6`.
3. Tokens `dn-a5b.7`; sign-off `dn-a5b.8`.

## Known issues & gotchas
- Cards must work with poor or missing photos, and must show Google Maps and photo-author credit.
- No feature code before `dn-a5b.8` closes.

## Decisions made this phase
- Visual direction is Two plates (`dn-a5b.2`). Reasons are in the `DESIGN.md` decisions table.
- Yellow marks the host and tomato marks the guest. Cobalt is the shared ground.
- Dark theme: ground `#0A1038`, panels `#18225C`, yellow for primary buttons and selected controls.
- Swiping starts by itself once the guest joins; there is no host "Start" button.
- Session codes are 6 letters and numbers. Radius runs 1 to 15 mi, default 2.
- Open question: the match mockup names the partner ("Sam"), but v1 has no accounts and no name field.
  The connect screens say "You" and "Them". The owner needs to choose before `dn-a5b.4`.
