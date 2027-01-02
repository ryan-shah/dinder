# Phase 2 Current Status

**Phase:** 2: Scaffold and data check (bd epic: `dn-gs0`)
**Last updated:** 2027-01-02

Work is on branch `phase-2-scaffold`, PR #1.

## Done (with verification evidence)

- `dn-gs0.2`, `.3`, `.4`: Flutter project, token theme, go_router shell. 9 tests pass and analyze is
  clean. Looked at on the live web preview (dark) and a Pixel 9 emulator (light and dark).
- `dn-gs0.5`: CI. Tests, Android build and PR preview are green on PR #1. `publish_pages.sh` was
  also run against a throwaway local remote. The main-site deploy and preview cleanup workflows
  first run when PR #1 merges.
- Places prices and terms re-checked and recorded in `DESIGN.md` under Constraints.
- `dn-gs0.1`: sampled 20 real restaurants. Findings are in the `DESIGN.md` log. The script and its
  output are deleted.

## In progress

- `dn-gs0.6`: the owner created the Firebase project, a Places key in `.env`, and daily quotas.
  Still to confirm: the budget alert, and that the key is restricted to Places API (New).

## Next steps

1. Get the owner's answer on those two points, then close `dn-gs0.6`.
2. Merge PR #1 once the owner agrees. Then check `https://ryan-shah.github.io/dinder/` loads and
   `pr-1/` is gone.
3. Follow "Phase completion" in `CLAUDE.md`.

## Known issues & gotchas

- Host and join are placeholders. Phase 3 builds the real screens, including Home's plate artwork.
- App icons are still Flutter's defaults (Phase 5).
- Node, Java, and the Firebase and gcloud CLIs are not on PATH. Phase 4 needs them.

## Decisions made this phase

- 2027-01-01: Android app ID is `com.dinder.dinder`, following DejaPoo. It can change until the
  first store release, but changing it means re-registering the app in Firebase.
- 2027-01-01: CI differences from DejaPoo are in the `DESIGN.md` log.
