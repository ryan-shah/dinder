# Phase 3 Handoff

**Phase:** 3: Swipe flow on fake data (bd epic: `dn-j7f`, closed 2027-01-02)

## Phase summary

Every approved screen is built and the whole flow is playable, as host or guest, with 24 made-up
places and a simulated partner. All data comes through three repository interfaces, so Phase 4 can
replace the fakes without touching the screens. Nothing talks to a server or to Google yet.

## Exit criteria: evidence

- The whole flow is playable in a web preview. PASS: played on PR #2's preview as a guest through to
  "No overlap", and on a local release build as a host through undo, a drag, a match and Done.
- Widget tests for swipe, undo, match, Done and no-match. PASS: `test/features/session_flow_test.dart`.
  The full suite is 186 tests.
- Android. PASS: CI's APK (0.1.22) on a Pixel 9 emulator, in light and dark: hosting, swiping both
  ways, undo, a match, Details, Done, and Back asking before it leaves. One swipe made just after the
  emulator booted did nothing; the next eight all worked. Not tried on a real phone.
- `README.md` updated. PASS: status and phase table.

## What changed

- `lib/domain/`: `Restaurant`, `Session` and the repository interfaces
- `lib/data/providers.dart`: the providers screens read; the place to swap in live repositories
- `lib/data/fake/`: the fakes, their places, and `DemoOptions`
- `lib/features/start/`: Home, host setup, join, dead ends, demo options
- `lib/features/session/`: one route, `/session/:id`. `session_screen.dart` picks the view from the
  `Session` state, so screens never navigate to each other.
- `lib/ui/widgets/`: `FlowPage` (phone-width page), `PlateScene` (illustrations), place parts, buttons

## How to verify

```bash
flutter pub get
flutter analyze                 # no issues
flutter test --timeout 30s      # 186 tests pass
flutter run -d chrome           # "Options" on Home picks the partner and the failure states
```

## Decisions & deviations from DESIGN.md

See the `dn-j7f` entry of 2027-01-02 in the `DESIGN.md` log.

## Deferred work

- `dn-j7f.1` Tune motion timings. Needs a person with a real phone, so it moved to Phase 5.
- `dn-ehm.1` Choose how the guest's cards are fetched.

## Pointers for next phase

- Live repositories replace the three providers at the top of `lib/data/providers.dart`. Keep the
  fakes for `DEMO_MODE=true`, so previews stay free. The public site also runs the demo today; decide
  when it switches.
- If `getCards` leaves out a place that is in the deck, the app stays on the loading screen. Live data
  can do that when a place closes, so drop such places from the deck.
- The deck loads the next card's photo early. Each session can bill one photo nobody sees.
- Providers never retry by themselves (`_never` in `providers.dart`), because retries would be billed.
- Location permission is faked: no GPS, no permission text, and a typed place is not looked up.
- Reloading the page ends the session ("No session here"). Resuming needs the live backend.
- The host can save new settings while the guest is joining. The fake rebuilds the deck; the live
  version needs a server-side rule for it.
- Don't put a `LayoutBuilder` inside `FlowPage`; it measures its children's natural height.
- This machine has 8 GB of RAM, too little for a local APK build. Use the APK from CI's Android Build
  run, and start the emulator with `-no-window` when nothing else heavy is running.
