#!/usr/bin/env python3
"""Bundle the current liturgical year of calendar data for first launch.

The app still refreshes from the API; the seed only guarantees the Today tab
has something to show before the first successful download.
"""
import datetime as dt
import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "CatholicDaily" / "Resources" / "Seed"
BASE = "https://litcal.johnromanodorazio.com/api/dev/calendar"


def liturgical_year(today: dt.date) -> int:
    """A liturgical year is labelled by the year it ends in."""
    start = dt.date(today.year, 11, 27)
    while start.weekday() != 6:  # Sunday
        start += dt.timedelta(days=1)
    return today.year + 1 if today >= start else today.year


def main() -> None:
    year = liturgical_year(dt.date.today())
    url = f"{BASE}?year={year}&locale=en"
    with urllib.request.urlopen(url, timeout=60) as response:
        payload = json.load(response)

    OUT.mkdir(parents=True, exist_ok=True)
    target = OUT / "calendar.json"
    target.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    days = len(payload.get("litcal", []))
    print(f"{target}: liturgical year {year}, {days} days, {target.stat().st_size / 1e3:.0f} KB")


if __name__ == "__main__":
    main()
