# Phase 2 Handoff

**Phase:** 2: Scaffold and data check (bd epic: `dn-gs0`, closed 2027-01-02)

## Phase summary

The Flutter app shell runs on web and Android with the approved colors and fonts. CI tests every PR,
builds an APK and publishes a web preview; merging to `main` updates the public site. A sample of 20
real restaurants confirmed the card design works, with two small rules for Phase 3. Host and Join
are still placeholder screens.

## Exit criteria: evidence

- Themed shell runs on web and Android. PASS: looked at on the public site and on a Pixel 9 emulator
  in light and dark. iOS is set up but has never been built, because that needs a Mac.
- CI and PR previews are green. PASS: tests, Android build and preview passed on PR #1. After the
  merge, the site deploy and preview cleanup passed too: the site loads and `pr-1/` returns 404.
- Places findings are recorded. PASS: `DESIGN.md`, under Constraints and the 2027-01-02 log entry.
- Firebase project with a budget alert and quota caps (`dn-gs0.6`). PASS: confirmed by the owner on
  2027-01-02, along with a key restricted to Places API (New). Not checked from here.
- `README.md` updated. PASS: Phase 2 marked done, Phase 3 next, link to the site added.

## What changed

- `lib/app.dart`, `lib/main.dart`, `lib/app_config.dart`: app start, `APP_VERSION` and `DEMO_MODE`
- `lib/ui/theme/`: colors, type, spacing and motion copied from `designs/ui/tokens.json`
- `lib/ui/routing/app_router.dart`: `/`, `/host`, `/join` and `/join/:code`
- `lib/ui/widgets/ground_scaffold.dart`: screen background, text color and status bar icons
- `lib/features/home/`, `lib/features/placeholder/`; `lib/data/` and `lib/domain/` are empty
- `.github/workflows/`, `tool/ci_version.sh`, `tool/publish_pages.sh`

## How to verify

```bash
flutter pub get
flutter analyze                 # no issues
flutter test --timeout 30s      # 9 tests pass
flutter run -d chrome
```

Public site: https://ryan-shah.github.io/dinder/ (redirects to the owner's domain)

## Decisions & deviations from DESIGN.md

CI differences from DejaPoo and the sample findings are in the `DESIGN.md` log. Also decided:

- **App ID:** `com.dinder.dinder`, following DejaPoo. Changing it later means registering the app
  again in Firebase. It can't change after a store release.
- **Flutter version:** CI pins 3.44.4, the local version. Bump both together.
- **No code generation:** Riverpod providers are written by hand until that becomes a burden.

## Deferred work

- `dn-ehm.1` Choose how the guest's cards are fetched. Fetching by ID costs 20 calls per deck.
- `dn-8yn.1` Signed APK releases. CI's APKs use a debug key that changes between builds, so a new one
  may not install over an old one.
- App icons and the splash screen are Flutter's defaults until Phase 5.

## Pointers for next phase

- Start with `dn-j7f`. Expand it into child issues and create `designs/PHASE_3_CURRENT_STATUS.md`.
- Read "Decisions & deviations" in `PHASE_1_HANDOFF.md`. It lists behavior Phase 3 must build.
- Card names: two lines at most, then "..."; Details shows the full name. Put names of 50 or more
  characters in the fake data.
- Real first photos are mostly buildings, so make cuisine easy to read on the card. Include
  storefront-style placeholders in the fake data, not only food.
- Use `GroundScaffold` for every screen. Read text styles from a context below it, as `HomeScreen`
  does with `Builder`, or the text color will be wrong.
- Only PR builds set `DEMO_MODE=true`. The public site doesn't, so decide what it shows once the
  fake-data flow exists.
- Nothing in Phase 3 needs the Places key. It lives in the owner's gitignored `.env`.
- The photo quota is 32 a day, less than one real session. Raise it in Phase 4.
- Phase 4 needs Node, Java and the Firebase CLI, which are not on PATH here.
