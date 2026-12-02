# Catholic Daily

A small, native iOS 17+ SwiftUI app for daily Catholic reading. Offline Bible, cached liturgical calendar, reading streak, and verse highlights. No third-party packages.

## Run it

```sh
open CatholicDaily.xcodeproj
```

| Today | Reader | Polish |
| --- | --- | --- |
| ![Today](Screenshots/today.png) | ![Reader](Screenshots/reader.png) | ![Polish](Screenshots/polish.png) |

Select an iOS 17+ simulator or device and run. The project is generated, so after editing `project.yml` run `xcodegen generate` (Homebrew: `brew install xcodegen`). The generated `CatholicDaily.xcodeproj` is checked in.

## What it does

**Today** shows the liturgical day: season, colour, celebration, and the Mass readings. On first launch it reads a bundled year of calendar data, then refreshes from the API and stores the result in SwiftData. A failed refresh leaves the cached day on screen.

**Bible** lists the 73-book Catholic canon, opens a chapter, and lets you tap a verse to highlight it. Highlights and notes are stored in SwiftData.

**Saved** shows the reading streak and every highlight.

**Settings** switches between English, Polish, and Ukrainian, sets the reader size, and clears the calendar cache.

## Structure

```
CatholicDaily/
  App/        App entry point, SwiftData container, Today model
  Models/     Canon table, scripture loader, SwiftData models
  Services/   Calendar client, reference parser, localization, highlights
  Views/      Today, Bible, reader, saved, settings
  Resources/  Scripture JSON, seeded calendar, assets
Scripts/      Data build scripts and the test harness
Tests/        Model-layer checks
```

### Scripture text

`Resources/Scripture/en.json` holds the Douay-Rheims (73 books). `pl.json` is the Updated Gdańsk Bible (66 books) and `uk.json` is Ivan Ohienko's translation (66 books). When a book is missing from the selected edition the reader falls back to the Douay-Rheims and names the edition it used.

Rebuild the files with:

```sh
./Scripts/fetch_sources.sh
```

### Liturgical calendar

The app reads [LitCal](https://litcal.johnromanodorazio.com), a free calendar API with no key. One request returns a whole liturgical year, which the app stores per day in SwiftData. The API labels a year by the year it ends in, so December belongs to the next year.

Celebration names come from the API in English. The app translates weekday ferias, season Sundays, Marian Saturdays, late Advent days, and a table of major feasts into Polish and Ukrainian. Other names fall back to English.

The API has no Polish or Ukrainian lectionary, so reading references are localized client side by the book table in `Models/Books.swift`.

### Seed calendar

`Resources/Seed/calendar.json` is a snapshot of the current liturgical year, so the Today tab works before the first download. Regenerate it with:

```sh
python3 Scripts/build_seed.py
```

## Tests

The model layer compiles as a macOS executable and checks the canon table, reference parser, psalm numbering, liturgical year arithmetic, streak math, translations, the real calendar payload, and the bundled scripture files:

```sh
./Scripts/run_tests.sh
```

The SwiftUI views and the SwiftData container need a simulator, so they are covered by UI tests instead:

```sh
./Scripts/run_ui_tests.sh
```

The script boots a simulator named `CatholicDaily` (override with `DEVICE_NAME`), removes the app so each run starts clean, and drives the real UI: open a reading, highlight a verse, relaunch to check the highlight persisted, browse Genesis, switch to Polish, and open a deuterocanonical book to confirm the fallback edition is named. Screenshots from each step land in the result bundle at `.build/result.xcresult`.

## Data notes

- Douay-Rheims text: public domain, [digitalhydra/Bible-DouayRheims](https://github.com/digitalhydra/Bible-DouayRheims).
- Polish and Ukrainian texts: [getbible.net](https://api.getbible.net).
- Psalm numbers follow the Vulgate, as in the Douay-Rheims. The reader maps modern lectionary references to Vulgate chapters.
- The Ukrainian text includes Psalm 151, which the Catholic canon does not.
- The Polish and Ukrainian editions cover the 66-book canon only.
