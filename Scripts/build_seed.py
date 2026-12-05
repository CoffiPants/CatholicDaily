#!/usr/bin/env python3
"""Bundle the current liturgical year of calendar data for first launch.

The app still refreshes from the API; the seed only guarantees the Today tab
has something to show before the first successful download. LitCal does not
publish readings for Sundays and solemnities in the current year, so those
come from The Daily Missal. One event per day is kept: the day's own Mass,
never an anticipated vigil with no readings.
"""
import datetime as dt
import json
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "CatholicDaily" / "Resources" / "Seed"
CALENDAR = "https://litcal.johnromanodorazio.com/api/dev/calendar"
MISSAL = "https://thedailymissal.com/api/v1/day"


def liturgical_year(today: dt.date) -> int:
    """A liturgical year is labelled by the year it ends in."""
    start = dt.date(today.year, 11, 27)
    while start.weekday() != 6:  # Sunday
        start += dt.timedelta(days=1)
    return today.year + 1 if today >= start else today.year


def gospel(event: dict) -> str:
    readings = event.get("readings")
    return readings.get("gospel", "") if isinstance(readings, dict) else ""


def preferred(events: list[dict]) -> dict:
    own = [event for event in events if not event["event_key"].endswith("_vigil")]
    for event in own:
        if gospel(event):
            return event
    if own:
        return own[0]
    for event in events:
        if gospel(event):
            return event
    return events[0]


def fill_readings(event: dict) -> dict:
    if gospel(event):
        return event
    day = event["date"][:10]
    request = urllib.request.Request(
        f"{MISSAL}/{day}.json?cal=general",
        headers={"User-Agent": "CatholicDaily/1.0"},
    )
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            payload = json.load(response)
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        return event

    readings = {
        "first_reading": "",
        "responsorial_psalm": "",
        "second_reading": "",
        "gospel_acclamation": "",
        "gospel": "",
    }
    for item in payload.get("ordinaryForm", {}).get("readings", []):
        citation = item.get("citation") or (item.get("alternatives") or [""])[0]
        kind = item.get("kind")
        key = {
            "first": "first_reading",
            "psalm": "responsorial_psalm",
            "second": "second_reading",
            "gospel": "gospel",
            "acclamation": "gospel_acclamation",
        }.get(kind)
        if key:
            readings[key] = citation
    if readings["gospel"]:
        event["readings"] = readings
    return event


def main() -> None:
    year = liturgical_year(dt.date.today())
    with urllib.request.urlopen(f"{CALENDAR}?year={year}&locale=en", timeout=60) as response:
        payload = json.load(response)

    by_day: dict[str, list[dict]] = {}
    for event in payload.get("litcal", []):
        by_day.setdefault(event["date"][:10], []).append(event)

    merged = []
    for index, day in enumerate(sorted(by_day), start=1):
        merged.append(fill_readings(preferred(by_day[day])))
        if index % 50 == 0:
            print(f"  {index}/{len(by_day)} days")
        time.sleep(0.05)

    payload["litcal"] = merged
    OUT.mkdir(parents=True, exist_ok=True)
    target = OUT / "calendar.json"
    target.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    missing = sum(1 for event in merged if not gospel(event))
    print(f"{target}: liturgical year {year}, {len(merged)} days, {missing} without a Gospel, {target.stat().st_size / 1e3:.0f} KB")


if __name__ == "__main__":
    main()
