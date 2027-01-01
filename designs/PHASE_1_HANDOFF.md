# Phase 1 Handoff

**Phase:** 1: UI design (bd epic: `dn-a5b`, closed 2027-01-01)

## Phase summary

The full v1 interface is designed and approved by the owner in the "Two plates" direction. Every
screen and state in `DESIGN.md` exists in light and dark at phone size, with one wide web layout for
swiping and an app icon concept. Tokens are final and ready to become the Flutter theme. There is
still no app code.

## Exit criteria: evidence

- Owner approves the flow. PASS: approved by the owner on 2027-01-01 (`dn-a5b.8`), after each group
  of screens was shown to them.
- `designs/ui/` holds the screens. PASS: 62 PNGs and 62 matching HTML pages, covering every row of
  the Phase 1b table. All were rendered in Chrome and looked at; nothing overlapped or was cut off.
- A token sheet covering color, type, spacing, radii and motion maps to `ColorScheme`. PASS:
  `designs/ui/tokens.json`, explained in `designs/ui/README.md`.
- Text contrast meets WCAG AA (from `dn-a5b.7`). PASS: `check_contrast.py` reports 38 ok, 0 failures.
- `README.md` updated. PASS: Phase 1 marked done, Phase 2 next, link to the designs added.

## What changed

- `designs/ui/README.md`: how to use the tokens, color rules, and an index of the screens
- `designs/ui/tokens.json`, `designs/ui/check_contrast.py`
- `designs/ui/png/`, `designs/ui/html/`
- `designs/DESIGN.md`: visual direction, optional names, `leftAt`, and dated log entries

The editable canvas is private to the owner: https://claude.ai/artifact/SfrpdZomHPtvorPFxDe9HR

## How to verify

```bash
python designs/ui/check_contrast.py   # exits 0, no FAIL lines
ls designs/ui/png | wc -l             # 62
```

Open `designs/ui/html/HomeLight.html` in a browser to click through the flow.

## Decisions & deviations from DESIGN.md

Deviations are in the `DESIGN.md` log: optional names, the lighter tomato, and two added screens.
Behavior decided while designing, which Phases 3 and 4 must implement:

- **Names:** optional, 20 characters at most, and fall back to "Them".
- **Codes and radius:** codes are 6 letters and numbers. Radius is 1 to 15 mi, default 2.
- **Start:** swiping starts by itself once the guest joins. There is no host "Start" button.
- **Undo:** takes back the last swipe only, and not one that already made a match.
- **Done:** opens the match list. While places are left, "Back to swiping" returns to the deck, so
  clear `finishedAt` when someone goes back.
- **Offline:** loaded cards can still be swiped. Swipes are sent on reconnect.
- **No results:** only the host can change settings. The guest waits or leaves.
- **Partner left:** shows only if they tap "Leave session" before finishing. Existing matches stay.
  With no matches, hide the matches button and change the text. Closing the app is not leaving.
- **Details:** no reviews. They may not be saved and could raise the Places cost tier.
- **Photos:** one per card. More load only on tap, or from "More photos" on wide screens.
- **Directions:** open Google Maps. v1 has no map and no "pick the winner" step.
- **Color meaning:** yellow is the host, tomato is the guest, and overlapping plates mean a match.

## Deferred work

- `dn-j7f.1` Tune motion timings in the running app. The mockups are still, so the values are guesses.
- `dn-j7f.2` Wide layouts for the screens other than swiping. Phase 1 called for only one.
- `dn-41w.1` Trademark check on the icon and name. Overlapping red and yellow circles can resemble
  Mastercard's logo.

## Pointers for next phase

- Start with `dn-gs0`. Expand the epic into child issues, and create
  `designs/PHASE_2_CURRENT_STATUS.md` from the template.
- `dn-gs0.1` (real Google Places sample) can change the design. Check the round photo crop, missing
  photos, long restaurant names and missing hours or prices against the mockups early.
- Build the theme from `tokens.json`: set `ColorScheme` explicitly, not with `fromSeed`, and put the
  rest in a `ThemeExtension`. Bundle both fonts.
- If a screen changes, update the canvas and `designs/ui/` together and rerun the contrast check.
  The owner may edit the canvas, so read its live files first (see `bd memories canvas`).
- Never show two whole yellow and tomato circles as a badge or logo.
