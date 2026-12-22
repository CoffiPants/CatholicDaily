# Catholic Daily

A small, native iOS 17+ SwiftUI app for daily Catholic reading. Offline Bible, cached liturgical calendar, reading streak, and verse highlights. No third-party packages.

## Get the app

[Releases](https://github.com/CoffiPants/CatholicDaily/releases) carry an unsigned IPA. iOS will not install it as it is: sign it first with your own Apple ID or certificate, using [Sideloadly](https://sideloadly.io), [AltStore](https://altstore.io), or [FlareStore](https://flarestore.vip). A free Apple ID signs for 7 days, a paid developer account for a year.

Or build it yourself from source, as below.

## Run it

```sh
open CatholicDaily.xcodeproj
```

| Gospel | Readings | Polish |
| --- | --- | --- |
| ![Gospel](Screenshots/gospel.png) | ![Readings](Screenshots/readings.png) | ![Polish](Screenshots/polish.png) |

Select an iOS 17+ simulator or device and run. The project is generated, so after editing `project.yml` run `xcodegen generate` (Homebrew: `brew install xcodegen`). The generated `CatholicDaily.xcodeproj` is checked in.

### Sideload to an iPhone

```sh
./Scripts/package_ipa.sh
open -a FlareStore .build/CatholicDaily-unsigned.ipa
```

FlareStore imports the app under Unsigned Apps. Press Sign, then Install, and pick the connected phone. The certificate and provisioning profile come from FlareStore; the profile must list the phone's UDID. Rebuild and reinstall after code changes.

## What it does

The app opens on **Gospel**, with today's Gospel already rendered. The date sits in a small line above the reference; the liturgical season and celebration sit below the passage. Swipe left or right to move through the days, and tap Today to return. The book button in the toolbar and the link under the passage open the full chapter.

On first launch the app reads a bundled year of calendar data, then refreshes from the API and stores the result in SwiftData. A failed refresh leaves the cached day on screen. LitCal's current year carries ferial readings only, so Sundays and solemnities come from The Daily Missal and are cached with the day.

**Readings** lists the first reading, psalm, second reading, acclamation, and Gospel for the day. The Gospel row returns to the Gospel tab; the others push a reading screen with a link to the full chapter. Swiping moves both tabs through the same day.

**Bible** lists the 73-book Catholic canon, opens a chapter, and lets you tap a verse to highlight it. A long press opens the colour palette, where the swatches show their real tints. Highlights and notes are stored in SwiftData.

**Saved** opens from the bookmark button in the toolbar on either tab. It shows the reading streak and every highlight.

Between 8pm and midnight, if today's reading has not been opened, a Live Activity on the Lock Screen and Dynamic Island shows the streak at risk and counts down to midnight. It clears as soon as a reading opens.

**Settings** switches between English, Polish, and Ukrainian, sets the reader size, and lists the bundled scripture editions and data sources under About.

## Structure

```
CatholicDaily/
  App/        App entry point, tab router, SwiftData container, Today model
  Models/     Canon table, scripture loader, SwiftData models
  Services/   Calendar client, reference parser, localization, highlights
  Views/      Gospel, readings, Bible, reader, saved, settings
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

`Resources/Seed/calendar.json` is a snapshot of the current liturgical year, so the Gospel and Readings tabs work before the first download. Regenerate it with:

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

The script boots a simulator named `CatholicDaily` (override with `DEVICE_NAME`), removes the app so each run starts clean, and drives the real UI: confirm the Gospel is open on launch, highlight a verse, check it in Saved, relaunch to confirm it persisted, visit the Readings tab, browse Genesis, switch to Polish, open a deuterocanonical book to confirm the fallback edition is named, pick a colour from the long-press palette, swipe to the next day, and open the full chapter from the Gospel. Screenshots from each step land in the result bundle at `.build/result.xcresult`.

## Data notes

- Douay-Rheims text: public domain, [digitalhydra/Bible-DouayRheims](https://github.com/digitalhydra/Bible-DouayRheims).
- Polish and Ukrainian texts: [getbible.net](https://api.getbible.net). The Polish Updated Gdańsk Bible is copyrighted by Fundacja Wrota Nadziei and licensed for free non-commercial distribution. The Ukrainian Ohienko text is public domain.
- Psalm numbers follow the Vulgate, as in the Douay-Rheims. The reader maps modern lectionary references to Vulgate chapters.
- The Ukrainian text includes Psalm 151, which the Catholic canon does not.
- The Polish and Ukrainian editions cover the 66-book canon only.

## License

The source code is MIT licensed, see [LICENSE](LICENSE). The bundled scripture files keep their own terms, listed in [NOTICE.md](NOTICE.md).
