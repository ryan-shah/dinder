# Dinder UI: tokens and screens

The approved look is **Two plates**. This folder is the reference for building the Flutter theme
(Phase 2) and the screens (Phase 3).

- `tokens.json`: every color, type, spacing, radius, size and motion value
- `png/`: each screen at 2x, in light and dark
- `html/`: the same screens as standalone pages, for reading exact sizes (fonts load from Google Fonts)
- `check_contrast.py`: checks the text color pairs against WCAG AA. Run it after changing a color.

Restaurants, people, addresses and links in the mockups are invented. Photos are drawn placeholders.

## Color

| Name | Value | Used for |
|---|---|---|
| Cobalt | `#1F35C7` | Shared moments, selected controls, like (light) |
| Yellow | `#FFD84D` | The host's plate, main button on cobalt and in dark |
| Tomato | `#F34E35` | The guest's plate, errors, the no-photo plate |
| Navy | `#0E1650` | Text, nope (light), main button on yellow and tomato |
| Night | `#0A1038` | Every dark-theme background |

- `colorScheme` in `tokens.json` maps one to one to Flutter's `ColorScheme`. Set it explicitly;
  `ColorScheme.fromSeed` would change these colors.
- `themeExtension` holds what `ColorScheme` can't express: screen backgrounds, plates, and the
  nope and like buttons. Build it as a `ThemeExtension`.
- In light theme the background shows whose screen it is: yellow for host setup, swiping and match
  lists, tomato for the guest joining, cobalt for shared moments. Dark theme always uses night.
- Overlapping plates mean a match or two people connected. Keep them apart when there is no match.
- Never show two whole yellow and tomato circles as a small badge or logo. It looks like Mastercard.
- White on tomato is for large initials only. Use navy for normal text on tomato.

## Type

Bowlby One for headings, Figtree for everything else. Bundle both in the app. The mockups vary by a
pixel or two from the scale in `tokens.json`; the scale wins. Support system text scaling: screens
scroll when content outgrows them, as host setup already does when location is denied.

## Layout

- Spacing steps are 4, 8, 12, 16, 24 and 32. Phone side margin is 16 for cards and 22 for buttons.
- Touch targets are at least 44. Main buttons are 62 tall and fully rounded.
- From 1000 px wide, the card sits beside the match list (`WideLight`, `WideDark`). Keys: left arrow
  is nope, right arrow is yes, Z is undo.

## Motion

These values are a starting point, since the mockups are still. Tune them in Phase 3.

- **Swipe:** the card follows the finger and tilts up to 9 degrees. The stamp fades in from 10% of
  the card width. Past 30% it leaves in 220 ms; otherwise it springs back in 260 ms.
- **Match:** both plates slide in and overlap in 450 ms, then the photo appears in 200 ms.
- **Reduced motion:** replace slides, tilts and springs with a 120 ms fade.

## Screens

Each name has a `Light` and a `Dark` version, except the icon.

| Step | Files |
|---|---|
| Start | `Home` |
| Host | `Setup`, `SetupPlace`, `SetupDenied`, `Lobby` |
| Guest | `Join`, `JoinBad`, `JoinExpired`, `JoinFull` |
| Both in | `Connected` |
| Swipe | `Swipe`, `PoorPhoto`, `NoPhoto`, `Details`, `SwipeLike`, `SwipeNope`, `Undo` |
| Swipe states | `Loading`, `Offline`, `NoResults`, `NoResultsGuest`, `PartnerLeft` |
| Match | `Match` |
| Finish | `MatchesMid`, `MatchesLive`, `Matches`, `Waiting`, `NoMatches`, `MatchDetails` |
| Wide web | `Wide` |
| App icon | `Icon`, `IconSheet` |

Every screen that shows a place keeps the Google Maps credit, and each photo keeps its author credit
with a link to the photo on Google Maps.
