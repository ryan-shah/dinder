"""Check every text/background pair in tokens.json against WCAG AA. Exits 1 on failure."""
import json
import pathlib
import sys

tokens = json.loads((pathlib.Path(__file__).parent / "tokens.json").read_text(encoding="utf-8"))

# (foreground, background, minimum). 4.5 is body text, 3.0 is large text, icons and field borders.
SCHEME = [
    ("onPrimary", "primary", 4.5),
    ("onSecondary", "secondary", 4.5),
    ("onTertiary", "tertiary", 4.5),
    ("onError", "error", 4.5),
    ("onSurface", "surface", 4.5),
    ("onSurface", "surfaceContainerHigh", 4.5),
    ("onSurface", "surfaceContainerHighest", 4.5),
    ("onSurfaceVariant", "surface", 4.5),
    ("onInverseSurface", "inverseSurface", 4.5),
    ("outline", "surface", 3.0),
]
EXTENSION = [
    ("onGroundShared", "groundShared", 4.5),
    ("onGroundHost", "groundHost", 4.5),
    ("onGroundGuest", "groundGuest", 4.5),
    ("onNope", "nope", 4.5),
    ("onLike", "like", 4.5),
    ("onActionOnShared", "actionOnShared", 4.5),
    ("onActionOnColor", "actionOnColor", 4.5),
    ("onSecondaryAction", "secondaryAction", 4.5),
]


def luminance(color):
    channels = [int(color[i : i + 2], 16) / 255 for i in (1, 3, 5)]
    r, g, b = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    low, high = sorted((luminance(a), luminance(b)))
    return (high + 0.05) / (low + 0.05)


failed = False
for mode in ("light", "dark"):
    for group, pairs in (("colorScheme", SCHEME), ("themeExtension", EXTENSION)):
        colors = tokens[group][mode]
        for fg, bg, minimum in pairs:
            ratio = contrast(colors[fg], colors[bg])
            ok = ratio >= minimum
            failed |= not ok
            print(f"{'ok  ' if ok else 'FAIL'} {mode:5} {ratio:5.2f} (min {minimum}) {fg} on {bg}")
    # Initials on the no-photo plate are 34 px or larger.
    ratio = contrast(tokens["brand"]["white"], tokens["brand"]["tomato"])
    failed |= ratio < 3.0
    print(f"{'ok  ' if ratio >= 3.0 else 'FAIL'} {mode:5} {ratio:5.2f} (min 3.0) initials on no-photo plate")
sys.exit(failed)
