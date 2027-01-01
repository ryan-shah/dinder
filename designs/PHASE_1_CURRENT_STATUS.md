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
- `dn-a5b.5`: finish screens, light and dark, on the canvas page "Finish" (12 artboards). The whole
  flow now links up in Play, from Home to directions. Not yet reviewed by the owner.
- `dn-a5b.6`: wide web swipe layout (light and dark) and app icon concept, on the canvas page "Web
  and icon". Not yet reviewed by the owner.
- `dn-a5b.7`: tokens, contrast check, and all screens as PNG and HTML in `designs/ui/`. Every screen
  was rendered and looked at. The canvas and the repo match.
- `dn-a5b.9`: added `SetupPlace` (type a place, no warning) and `PartnerLeft`, light and dark.

## In progress
- `dn-a5b.8`: waiting for the owner to walk the flow and sign off.

## Next steps
1. Get the owner's sign-off.
2. If screens change, update the canvas and `designs/ui/` together and rerun
   `python designs/ui/check_contrast.py`.
3. After sign-off: write `PHASE_1_HANDOFF.md` with the approval, follow "Phase completion" in
   `CLAUDE.md`, then start Phase 2.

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
- "Done" opens the match list. While places are left, "Back to swiping" returns to the deck, so
  `finishedAt` must be cleared when someone goes back.
- Directions open Google Maps. The app has no map or "pick the winner" step in v1.
- Overlapping plates always mean a match; waiting and no-match screens keep them apart.
- Wide web: card beside a live match list; details show without a tap, and still only one photo loads
  until "More photos". Keys: left is nope, right is yes, Z is undo.
- Icon: both plates run off the edges and the overlap holds a fork, which drops out at 32 px and
  below. Two whole red and yellow circles would look like Mastercard's logo, so avoid that form.
- Partner left: existing matches stay. With no matches, hide "See all matches" and change the text.
  It shows only when they leave before finishing; closing the app does not count.
