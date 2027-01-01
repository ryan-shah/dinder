"""Samples about 20 real restaurants to check the card design (dn-gs0.1).

Throwaway: delete it once the findings are in designs/DESIGN.md.

    python tool/places_sample.py "restaurants in <area>"

Reads GOOGLE_PLACES_API_KEY from the environment or the gitignored .env file.
One run makes 1 Text Search Enterprise call and up to 20 photo calls.

Prints totals only. The contact sheet goes to build/places_sample/, which is
gitignored: it holds Google content, so never commit it. Delete it after use.
"""

import html
import json
import os
import statistics
import sys
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API = "https://places.googleapis.com/v1/"
FIELDS = [
    "id", "displayName", "formattedAddress", "location", "primaryTypeDisplayName",
    "rating", "userRatingCount", "priceLevel", "priceRange",
    "currentOpeningHours", "googleMapsUri", "photos",
]


def api_key():
    key = os.environ.get("GOOGLE_PLACES_API_KEY", "")
    env = ROOT / ".env"
    if not key and env.exists():
        for line in env.read_text(encoding="utf-8-sig").splitlines():
            name, _, value = line.partition("=")
            if name.strip() == "GOOGLE_PLACES_API_KEY":
                key = value.strip().strip("\"'")
    if not key:
        sys.exit("Put GOOGLE_PLACES_API_KEY=... in .env (gitignored) first.")
    return key


def call(path, key, body=None, mask=None):
    headers = {"X-Goog-Api-Key": key, "Content-Type": "application/json"}
    if mask:
        headers["X-Goog-FieldMask"] = mask
    data = json.dumps(body).encode() if body else None
    request = urllib.request.Request(API + path, data=data, headers=headers)
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        sys.exit(f"Google returned {error.code}: {error.read().decode()[:600]}")


def summarize(places):
    total = len(places)
    lines = [f"Places: {total}"]
    for field in FIELDS:
        have = sum(1 for p in places if p.get(field) not in (None, "", []))
        lines.append(f"  {field:24} {have}/{total}")
    names = [len(p["displayName"]["text"]) for p in places if "displayName" in p]
    if names:
        lines.append(f"Name length: median {statistics.median(names)}, max {max(names)}")
    photos = [p["photos"] for p in places if p.get("photos")]
    if photos:
        first = [group[0] for group in photos]
        portrait = sum(1 for p in first if p["heightPx"] > p["widthPx"])
        small = sum(1 for p in first if min(p["heightPx"], p["widthPx"]) < 612)
        authors = sum(1 for p in first if p.get("authorAttributions"))
        lines += [
            f"Photos per place: min {min(map(len, photos))}, max {max(map(len, photos))}",
            f"First photo: {portrait} portrait, {small} smaller than the 2x plate (612 px), "
            f"{authors}/{len(first)} with an author",
        ]
    return "\n".join(lines)


def sheet(places, urls):
    cards = []
    for place, url in zip(places, urls):
        name = html.escape(place.get("displayName", {}).get("text", "(no name)"))
        photo = (place.get("photos") or [{}])[0]
        authors = ", ".join(
            html.escape(a.get("displayName", "")) for a in photo.get("authorAttributions", [])
        )
        source = html.escape(photo.get("googleMapsUri") or place.get("googleMapsUri", ""))
        image = f'<img src="{html.escape(url)}" alt="">' if url else "<div class=none>No photo</div>"
        cards.append(
            f"<figure>{image}<h2>{name}</h2><p>{place.get('rating', 'no rating')} · "
            f"{place.get('priceLevel', 'no price')}</p>"
            f'<p>Photo: {authors} · <a href="{source}">Google Maps</a></p></figure>'
        )
    return (
        "<!doctype html><meta charset=utf-8><title>Places sample</title><style>"
        "body{background:#FFD84D;color:#0E1650;font-family:sans-serif;display:flex;flex-wrap:wrap}"
        "figure{width:334px;margin:12px}"
        "img,.none{width:306px;height:306px;border-radius:50%;border:14px solid #1F35C7;object-fit:cover}"
        ".none{background:#F34E35;display:grid;place-items:center}h2{margin:8px 0}p{margin:4px 0}"
        "</style>" + "".join(cards)
    )


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    key = api_key()
    result = call(
        "places:searchText",
        key,
        {"textQuery": sys.argv[1], "includedType": "restaurant", "pageSize": 20},
        ",".join("places." + field for field in FIELDS),
    )
    places = result.get("places", [])
    if not places:
        sys.exit("No places found.")

    def photo_url(place):
        if not place.get("photos"):
            return None
        name = urllib.parse.quote(place["photos"][0]["name"])
        return call(f"{name}/media?maxWidthPx=800&skipHttpRedirect=true", key)["photoUri"]

    with ThreadPoolExecutor(4) as pool:
        urls = list(pool.map(photo_url, places))

    out = ROOT / "build" / "places_sample"
    out.mkdir(parents=True, exist_ok=True)
    (out / "sheet.html").write_text(sheet(places, urls), encoding="utf-8")
    print(summarize(places))
    print(f"Calls: 1 search, {sum(1 for u in urls if u)} photos")
    print(f"Sheet: {out / 'sheet.html'}")


if __name__ == "__main__":
    main()
