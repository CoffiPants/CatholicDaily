#!/usr/bin/env python3
"""Normalize public-domain Bible sources into the app's compact schema.

Input files are fetched by fetch_sources.sh into Scripts/sources/.
Output: Resources/Scripture/<lang>.json

Schema:
{
  "id": "en",
  "title": "Douay-Rheims",
  "books": { "<slug>": [ [ "verse 1", "verse 2" ], ... ] }
}

`books` preserves the Catholic 73-book order through the slugs listed in
BOOK_ORDER. Translations that only carry the 66-book canon fill a subset;
the reader falls back to the Douay-Rheims for missing books.
"""

import json
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = Path(__file__).resolve().parent / "sources"
OUT = ROOT / "CatholicDaily" / "Resources" / "Scripture"

# Catholic (Vulgate / Douay) order.
BOOK_ORDER = [
    "genesis", "exodus", "leviticus", "numbers", "deuteronomy",
    "josue", "judges", "ruth",
    "1-kings", "2-kings", "3-kings", "4-kings",
    "1-paralipomenon", "2-paralipomenon",
    "1-esdras", "2-esdras",
    "tobias", "judith", "esther", "job", "psalms", "proverbs",
    "ecclesiastes", "canticles", "wisdom", "ecclesiasticus",
    "isaias", "jeremias", "lamentations", "baruch", "ezechiel", "daniel",
    "osee", "joel", "amos", "abdias", "jonas", "micheas", "nahum",
    "habacuc", "sophonias", "aggeus", "zacharias", "malachias",
    "1-machabees", "2-machabees",
    "matthew", "mark", "luke", "john", "acts", "romans",
    "1-corinthians", "2-corinthians", "galatians", "ephesians",
    "philippians", "colossians", "1-thessalonians", "2-thessalonians",
    "1-timothy", "2-timothy", "titus", "philemon", "hebrews",
    "james", "1-peter", "2-peter", "1-john", "2-john", "3-john",
    "jude", "apocalypse",
]

# Protestant 66-book order mapped onto the Catholic index.
PROTESTANT_MAP = [
    0, 1, 2, 3, 4, 5, 6, 7,
    8, 9, 10, 11, 12, 13, 14, 15,
    18, 19, 20, 21, 22, 23, 26, 27,
    28, 30, 31, 32, 33, 34, 35, 36,
    37, 38, 39, 40, 41, 42, 43,
    46, 47, 48, 49, 50, 51, 52, 53,
    54, 55, 56, 57, 58, 59, 60, 61,
    62, 63, 64, 65, 66, 67, 68, 69,
    70, 71, 72,
]

CROSS_REF = re.compile(r"\*")


def clean(text: str) -> str:
    text = CROSS_REF.sub("", text)
    text = unicodedata.normalize("NFC", text)
    return re.sub(r"\s+", " ", text).strip()


def from_douay(path: Path) -> dict:
    raw = json.loads(path.read_text(encoding="utf-8"))
    if len(raw) != 73:
        raise SystemExit(f"expected 73 books, found {len(raw)}")
    books = {}
    for slug, (name, chapters) in zip(BOOK_ORDER, raw.items()):
        ordered = [chapters[c] for c in sorted(chapters, key=lambda k: int(k))]
        books[slug] = [
            [clean(v) for _, v in sorted(ch.items(), key=lambda kv: int(kv[0]))]
            for ch in ordered
        ]
    return books


def from_getbible(path: Path) -> dict:
    raw = json.loads(path.read_text(encoding="utf-8"))
    # getbible ships books out of order in some editions; `nr` is canonical.
    src = sorted(raw["books"], key=lambda book: book["nr"])
    if len(src) != 66:
        raise SystemExit(f"expected 66 books in {path.name}, found {len(src)}")
    books = {}
    for book, target in zip(src, PROTESTANT_MAP):
        chapters = []
        for ch in book["chapters"]:
            chapters.append([clean(v["text"]) for v in ch["verses"]])
        books[BOOK_ORDER[target]] = chapters
    return books


def write(lang_id: str, title: str, books: dict) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ordered = {slug: books[slug] for slug in BOOK_ORDER if slug in books}
    payload = {"id": lang_id, "title": title, "books": ordered}
    target = OUT / f"{lang_id}.json"
    target.write_text(
        json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    verses = sum(len(ch) for b in ordered.values() for ch in b)
    print(f"{target.name}: {len(ordered)} books, {verses} verses, {target.stat().st_size / 1e6:.1f} MB")


def main() -> None:
    write("en", "Douay-Rheims", from_douay(SOURCES / "douay_rheims.json"))
    if (SOURCES / "polugdanska.json").exists():
        write("pl", "Biblia Gdańska", from_getbible(SOURCES / "polugdanska.json"))
    if (SOURCES / "ukrogienko.json").exists():
        write("uk", "Огієнко", from_getbible(SOURCES / "ukrogienko.json"))


if __name__ == "__main__":
    main()
