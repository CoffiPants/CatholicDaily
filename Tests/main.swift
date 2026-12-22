import Foundation

// A plain executable harness for the model layer. The views and SwiftData
// container need a simulator; everything below is pure logic and can be
// checked on macOS with Scripts/run_tests.sh.

var failures = 0
var checks = 0

func check(_ condition: Bool, _ label: String) {
    checks += 1
    if !condition {
        failures += 1
        print("FAIL  \(label)")
    }
}

func equal<T: Equatable>(_ a: T, _ b: T, _ label: String) {
    checks += 1
    if a != b {
        failures += 1
        print("FAIL  \(label): got \(a), expected \(b)")
    }
}

// MARK: Canon

equal(Canon.books.count, 73, "canon has 73 books")
equal(Set(Canon.books.map(\.id)).count, 73, "book ids are unique")
equal(Set(Canon.books.map(\.order)).count, 73, "book order is dense")
equal(Canon.books.map(\.order), Array(1...73), "book order is 1...73")

for alias in ["Isaiah", "Isaias", "isa", "1 Corinthians", "1Cor", "1 corinthians",
              "Psalm", "Psalms", "ps", "Song of Songs", "Canticles",
              "Revelation", "Apocalypse", "Sirach", "Ecclesiasticus",
              "1 Samuel", "Tobit", "Nehemiah", "Acts of the Apostles"] {
    check(Canon.book(alias: alias.folded) != nil, "alias resolves: \(alias)")
}

equal(Canon.book(alias: "1 samuel")?.id, "1-kings", "1 Samuel maps to Douay 1 Kings")
equal(Canon.book(alias: "1 kings")?.id, "3-kings", "modern 1 Kings maps to Douay 3 Kings")
equal(Canon.book(alias: "revelation")?.id, "apocalypse", "Revelation maps to Apocalypse")

// MARK: References

let isaiah = ReadingReference.parse("Isaiah 11:1-10")
equal(isaiah?.book?.id, "isaias", "Isaiah reference book")
equal(isaiah?.chapter, 11, "Isaiah reference chapter")
equal(isaiah?.ranges, [1...10], "Isaiah reference verses")
equal(isaiah?.display(.en), "Isaias 11:1–10", "Isaiah displayed in English")
equal(isaiah?.display(.pl), "Izajasza 11:1–10", "Isaiah displayed in Polish")
equal(isaiah?.display(.uk), "Ісаї 11:1–10", "Isaiah displayed in Ukrainian")

let psalm = ReadingReference.parse("Psalm 72:1-2, 7-8, 12-13, 17")
equal(psalm?.book?.id, "psalms", "psalm reference book")
equal(psalm?.ranges.count, 4, "psalm has four verse ranges")
equal(psalm?.targetChapter, 71, "psalm 72 maps to Vulgate 71")

let corinthians = ReadingReference.parse("1 Corinthians 15:1-11")
equal(corinthians?.book?.id, "1-corinthians", "numbered book reference")
equal(corinthians?.chapter, 15, "numbered book chapter")
equal(corinthians?.ranges, [1...11], "numbered book verses")

let cf = ReadingReference.parse("Cf. Matthew 24:37-44")
equal(cf?.book?.id, "matthew", "Cf. prefix is stripped")
equal(cf?.ranges, [37...44], "Cf. reference verses")

let lettered = ReadingReference.parse("Isaiah 61:1-2a, 10-11")
equal(lettered?.ranges.count, 2, "letter suffixes are ignored")

let chapterOnly = ReadingReference.parse("Baruch 5")
equal(chapterOnly?.chapter, 5, "chapter without verses parses")
equal(chapterOnly?.ranges.isEmpty, true, "chapter without verses has no ranges")

let crossChapter = ReadingReference.parse("Matthew 9:35-38;10:1, 5a, 6-8")
equal(crossChapter?.segments.count, 2, "semicolon starts a new chapter")
equal(crossChapter?.segments[0].chapter, 9, "first segment chapter")
equal(crossChapter?.segments[0].ranges, [35...38], "first segment verses")
equal(crossChapter?.segments[1].chapter, 10, "second segment chapter")
equal(crossChapter?.segments[1].ranges, [1...1, 5...5, 6...8], "second segment verses")
equal(crossChapter?.display(.pl), "Mateusza 9:35–38; 10:1, 5, 6–8", "cross-chapter display")

let passion = ReadingReference.parse("Mark 14:1—15:47")
equal(passion?.segments.count, 2, "cross-chapter range has two segments")
equal(passion?.segments[0].ranges, [1...Int.max], "cross-chapter range runs to end of chapter")
equal(passion?.segments[1].ranges, [1...47], "cross-chapter range ends in the next chapter")

let alternative = ReadingReference.parse("Luke 1:26-38|Luke 1:39-47")
equal(alternative?.segments.count, 1, "alternatives collapse to the first")
equal(alternative?.segments.first?.ranges, [26...38], "first alternative verses")
equal(alternative?.display(.en), "Luke 1:26–38", "first alternative display")

check(ReadingReference.parse("") == nil, "empty reference is rejected")
check(ReadingReference.parse("|") == nil, "empty alternative is rejected")

// MARK: Fallback lectionary

let missalJSON = """
{"ordinaryForm":{"readings":[
 {"kind":"first","citation":"Isaiah 40:1-5, 9-11"},
 {"kind":"psalm","citation":"Psalm 85:9-12, 13-14"},
 {"kind":"second","citation":"2 Peter 3:8-14"},
 {"kind":"gospel","citation":"Mark 1:1-8"}
]}}
""".data(using: .utf8)!
let missal = try! DailyMissalService.decode(missalJSON)
equal(missal.firstReading, "Isaiah 40:1-5, 9-11", "fallback first reading")
equal(missal.psalm, "Psalm 85:9-12, 13-14", "fallback psalm")
equal(missal.secondReading, "2 Peter 3:8-14", "fallback second reading")
equal(missal.gospel, "Mark 1:1-8", "fallback gospel")

// MARK: Psalm numbering

for (hebrew, vulgate) in [(1, 1), (8, 8), (9, 9), (10, 9), (11, 10), (113, 112),
                          (114, 113), (115, 113), (116, 114), (117, 116),
                          (146, 145), (147, 146), (148, 148), (150, 150)] {
    equal(PsalmNumbering.vulgateChapter(for: hebrew), vulgate, "psalm \(hebrew) → Vulgate \(vulgate)")
}

// MARK: Liturgical year

let calendar = Calendar(identifier: .gregorian)
func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day))!
}

equal(LiturgicalYear.containing(date(2026, 12, 1), calendar: calendar), 2027, "December is the next liturgical year")
equal(LiturgicalYear.containing(date(2026, 11, 29), calendar: calendar), 2027, "first Sunday of Advent starts the year")
equal(LiturgicalYear.containing(date(2026, 11, 28), calendar: calendar), 2026, "Saturday before Advent stays in the old year")
equal(LiturgicalYear.containing(date(2026, 6, 1), calendar: calendar), 2026, "June stays in the current year")

// MARK: Streak

let today = date(2026, 12, 1)
let keys: Set<String> = [today.dayKey,
                         date(2026, 11, 30).dayKey,
                         date(2026, 11, 29).dayKey]
equal(Streak.current(from: keys, today: today), 3, "three consecutive days")
equal(Streak.current(from: Set([date(2026, 11, 30).dayKey]), today: today), 1, "yesterday keeps the streak alive")
equal(Streak.current(from: Set([date(2026, 11, 28).dayKey]), today: today), 0, "gap ends the streak")
equal(Streak.longest(from: keys), 3, "longest run")
equal(Streak.longest(from: [date(2026, 1, 1).dayKey, date(2026, 1, 3).dayKey, date(2026, 1, 4).dayKey]), 2, "longest run with a gap")

// MARK: Evening streak reminder

func time(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

let reminderEvening = date(2026, 12, 1)
equal(StreakSchedule.reminderStart(for: reminderEvening), time(1, 20, 0), "reminder starts at 20:00")
equal(StreakSchedule.dayEnd(for: reminderEvening), date(2026, 12, 2), "reminder ends at midnight")
check(!StreakSchedule.isReminderWindow(time(1, 19, 59)), "before 20:00 is outside the window")
check(StreakSchedule.isReminderWindow(time(1, 20, 0)), "20:00 is inside the window")
check(StreakSchedule.isReminderWindow(time(1, 23, 59)), "23:59 is inside the window")
check(!StreakSchedule.isReminderWindow(time(2, 0, 0)), "midnight ends the window")
equal(StreakSchedule.nextReminderStart(after: time(1, 15, 0)), time(1, 20, 0), "next reminder is this evening")
equal(StreakSchedule.nextReminderStart(after: time(1, 21, 0)), time(2, 20, 0), "next reminder after 20:00 is tomorrow")

equal(StreakActivityCopy.text(language: "en", streak: 3).title, "Streak at risk", "English reminder title")
equal(StreakActivityCopy.text(language: "en", streak: 1).dayCount, "1 day", "English singular day count")
equal(StreakActivityCopy.text(language: "en", streak: 0).dayCount, "", "zero streak has no day count")
equal(StreakActivityCopy.text(language: "pl", streak: 3).title, "Seria zagrożona", "Polish reminder title")
equal(StreakActivityCopy.text(language: "uk", streak: 3).title, "Серія під загрозою", "Ukrainian reminder title")

// MARK: Localization

let pl = Strings(language: .pl)
let uk = Strings(language: .uk)
let en = Strings(language: .en)

equal(pl.celebration("Tuesday of the 1st Week of Advent", key: "AdventWeekday1Tuesday"),
      "Wtorek I tygodnia Adwentu", "Polish feria translation")
equal(uk.celebration("Tuesday of the 1st Week of Advent", key: "AdventWeekday1Tuesday"),
      "Вівторок I тижня Адвенту", "Ukrainian feria translation")
equal(en.celebration("x", key: "OrdSunday14"), "14th Sunday in Ordinary Time", "ordinary Sunday pattern")
equal(pl.celebration("x", key: "Christmas"), "Narodzenie Pańskie", "Polish feast name")
equal(en.celebration("x", key: "Advent1"), "1st Sunday of Advent", "Advent Sunday grammar")
equal(pl.celebration("x", key: "Lent3"), "III Niedziela Wielkiego Postu", "Polish Lent Sunday")
equal(pl.celebration("x", key: "OrdSunday7"), "VII Niedziela zwykła", "Polish ordinary Sunday")
equal(uk.celebration("x", key: "SatMemBVM2"), "Субота, спомин Пресвятої Богородиці", "Ukrainian Marial Saturday")
equal(pl.celebration("x", key: "AdventWeekdayDec17"), "17 grudnia", "Polish late Advent day")
equal(en.celebration("x", key: "OrdWeekday22Thursday"), "Thursday of the 22nd week of Ordinary Time", "English feria grammar")
equal(uk.seasonName("ORDINARY_TIME"), "Звичайний час", "Ukrainian season name")
equal(pl.celebration("x", key: "AdventWeekday1Saturday"), "Sobota I tygodnia Adwentu", "Polish Advent Saturday")
equal(pl.celebration("Second Sunday of Advent Vigil Mass", key: "Advent2_vigil"), "II Niedziela Adwentu (Msza wigilijna)", "Polish vigil name")
equal(uk.celebration("Second Sunday of Advent Vigil Mass", key: "Advent2_vigil"), "II Неділя Адвенту (Вігілійна Меса)", "Ukrainian vigil name")
equal(pl.colourName("purple"), "Fioletowy", "Polish colour name")
equal(en.celebration("Untranslatable", key: "SomeUnknownKey"), "Untranslatable", "unknown celebration passes through")

// MARK: Calendar payload

let arguments = CommandLine.arguments
let fixtures = arguments.count > 1 ? arguments[1] : "fixtures"

if let data = try? Data(contentsOf: URL(fileURLWithPath: fixtures).appendingPathComponent("calendar-2027.json")) {
    let entries = (try? LiturgicalService.decode(data, year: 2027)) ?? []
    check(entries.count > 400, "calendar payload decodes (\(entries.count) days)")
    if let day = entries.first(where: { $0.dayKey == "2026-12-01" }) {
        equal(day.season, "ADVENT", "December 1 season")
        equal(day.colour, "purple", "December 1 colour")
        equal(day.readings.firstReading, "Isaiah 11:1-10", "December 1 first reading")
        equal(day.readings.gospel, "Luke 10:21-24", "December 1 gospel")
        equal(day.eventKey, "AdventWeekday1Tuesday", "December 1 event key")
        let translated = pl.celebration(day.name, key: day.eventKey)
        equal(translated, "Wtorek I tygodnia Adwentu", "December 1 celebration in Polish")
    } else {
        check(false, "December 1 present in calendar payload")
    }
    let missing = entries.filter { $0.dayKey.count != 10 }
    equal(missing.count, 0, "every day key is yyyy-MM-dd")
} else {
    print("SKIP  calendar fixture not found at \(fixtures)")
}

// MARK: Scripture files

func loadEdition(_ name: String) -> ScriptureEdition? {
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let url = root.appendingPathComponent("CatholicDaily/Resources/Scripture/\(name).json")
    guard let data = try? Data(contentsOf: url) else { return nil }
    return try? JSONDecoder().decode(ScriptureEdition.self, from: data)
}

for (code, expectedBooks) in [("en", 73), ("pl", 66), ("uk", 66)] {
    guard let edition = loadEdition(code) else {
        check(false, "\(code) scripture file decodes")
        continue
    }
    equal(edition.books.count, expectedBooks, "\(code) book count")
    check(edition.books.keys.allSatisfy { Canon.book(id: $0) != nil }, "\(code) uses canonical ids")

    if let genesis = edition.books["genesis"] {
        equal(genesis.count, 50, "\(code) Genesis has 50 chapters")
        check(!(genesis.first?.first?.isEmpty ?? true), "\(code) Genesis 1:1 is not empty")
        check(genesis.joined().joined().contains("*") == false, "\(code) has no cross-reference markers")
    } else {
        check(false, "\(code) includes Genesis")
    }

    if edition.books["psalms"] != nil {
        check((edition.books["psalms"]?.count ?? 0) >= 150, "\(code) has at least 150 psalms")
    }
}

if let english = loadEdition("en") {
    equal(english.books["john"]?[2].count, 36, "John 3 has 36 verses")
    check(english.books["matthew"] != nil, "English includes Matthew")
    check(english.books["2-machabees"] != nil, "English includes 2 Machabees")
    equal(english.books["1-kings"]?.count, 31, "Douay 1 Kings (1 Samuel) has 31 chapters")
    equal(english.title, "Douay-Rheims", "English edition title")
}

// MARK: Seed calendar

let seedURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("CatholicDaily/Resources/Seed/calendar.json")
if let data = try? Data(contentsOf: seedURL) {
    if let seed = try? LiturgicalService.decodeSeed(data) {
        equal(seed.year, LiturgicalYear.containing(.now), "seed covers the current liturgical year")
        check(seed.entries.count > 300, "seed decodes (\(seed.entries.count) days)")
        check(seed.entries.contains { $0.dayKey == Date.now.dayKey }, "seed includes today")
    } else {
        check(false, "seed calendar decodes")
    }
} else {
    print("SKIP  seed calendar not found")
}

// MARK: Report

print(failures == 0 ? "\nOK  \(checks) checks passed" : "\n\(failures) of \(checks) checks failed")
exit(failures == 0 ? 0 : 1)
