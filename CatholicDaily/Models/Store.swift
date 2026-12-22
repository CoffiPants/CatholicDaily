import Foundation
import SwiftData

/// A day on which the user opened a reading. Drives the streak.
@Model
final class ReadingDay {
    @Attribute(.unique) var dayKey: String
    var firstOpenedAt: Date

    init(dayKey: String, firstOpenedAt: Date = .now) {
        self.dayKey = dayKey
        self.firstOpenedAt = firstOpenedAt
    }
}

/// A verse the user marked, with an optional note.
@Model
final class Highlight {
    var bookID: String
    var chapter: Int
    var verse: Int
    var colourRaw: String
    var note: String
    var createdAt: Date

    init(bookID: String, chapter: Int, verse: Int, colourRaw: String = HighlightColour.amber.rawValue, note: String = "", createdAt: Date = .now) {
        self.bookID = bookID
        self.chapter = chapter
        self.verse = verse
        self.colourRaw = colourRaw
        self.note = note
        self.createdAt = createdAt
    }

    var colour: HighlightColour {
        HighlightColour(rawValue: colourRaw) ?? .amber
    }
}

/// Cached liturgical day, so the Gospel and Readings tabs work without a network.
@Model
final class LiturgicalDay {
    @Attribute(.unique) var dayKey: String
    var seasonRaw: String
    var colourRaw: String
    var celebrationName: String
    var celebrationKey: String
    var grade: String
    var firstReading: String
    var responsorialPsalm: String
    var secondReading: String
    var gospelAcclamation: String
    var gospel: String
    var liturgicalYear: Int
    var fetchedAt: Date

    init(entry: LiturgicalEntry, fetchedAt: Date = .now) {
        self.dayKey = entry.dayKey
        self.seasonRaw = entry.season
        self.colourRaw = entry.colour
        self.celebrationName = entry.name
        self.celebrationKey = entry.eventKey
        self.grade = entry.grade
        self.firstReading = entry.readings.firstReading
        self.responsorialPsalm = entry.readings.psalm
        self.secondReading = entry.readings.secondReading
        self.gospelAcclamation = entry.readings.acclamation
        self.gospel = entry.readings.gospel
        self.liturgicalYear = entry.liturgicalYear
        self.fetchedAt = fetchedAt
    }
}

/// Which calendar years have been downloaded.
@Model
final class CachedYear {
    @Attribute(.unique) var year: Int
    var fetchedAt: Date

    init(year: Int, fetchedAt: Date = .now) {
        self.year = year
        self.fetchedAt = fetchedAt
    }
}

enum HighlightColour: String, CaseIterable, Identifiable {
    case amber, sage, sky, rose, lilac

    var id: String { rawValue }

    func name(_ language: AppLanguage) -> String {
        switch (self, language) {
        case (.amber, .en): "Amber"
        case (.amber, .pl): "Bursztyn"
        case (.amber, .uk): "Бурштин"
        case (.sage, .en): "Sage"
        case (.sage, .pl): "Szałwia"
        case (.sage, .uk): "Шавлія"
        case (.sky, .en): "Sky"
        case (.sky, .pl): "Błękit"
        case (.sky, .uk): "Небо"
        case (.rose, .en): "Rose"
        case (.rose, .pl): "Róża"
        case (.rose, .uk): "Троянда"
        case (.lilac, .en): "Lilac"
        case (.lilac, .pl): "Liliowy"
        case (.lilac, .uk): "Бузок"
        }
    }
}

/// A single festal or ferial day as returned by the calendar API.
struct LiturgicalEntry: Sendable {
    let dayKey: String
    let season: String
    let colour: String
    let name: String
    let eventKey: String
    let grade: String
    let readings: Readings
    let liturgicalYear: Int

    struct Readings: Sendable {
        var firstReading = ""
        var psalm = ""
        var secondReading = ""
        var acclamation = ""
        var gospel = ""
    }
}

extension LiturgicalDay {
    var entry: LiturgicalEntry {
        LiturgicalEntry(
            dayKey: dayKey,
            season: seasonRaw,
            colour: colourRaw,
            name: celebrationName,
            eventKey: celebrationKey,
            grade: grade,
            readings: .init(
                firstReading: firstReading,
                psalm: responsorialPsalm,
                secondReading: secondReading,
                acclamation: gospelAcclamation,
                gospel: gospel
            ),
            liturgicalYear: liturgicalYear
        )
    }

    var hasReadings: Bool {
        !firstReading.isEmpty || !gospel.isEmpty
    }
}

/// Today, or a date pinned with `-appDate yyyy-MM-dd`. UI tests pin the date
/// so readings do not change under them.
enum AppClock {
    private static let pinned: Date? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-appDate"),
              arguments.indices.contains(index + 1)
        else { return nil }

        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: arguments[index + 1]).map {
            Calendar.current.startOfDay(for: $0)
        }
    }()

    static var today: Date {
        pinned ?? Calendar.current.startOfDay(for: .now)
    }

    static var isPinned: Bool {
        pinned != nil
    }

    static func isToday(_ date: Date) -> Bool {
        Calendar.current.isDate(date, inSameDayAs: today)
    }
}

extension Date {
    var dayKey: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
}

enum Streak {
    /// Consecutive days ending today (or yesterday, so a streak is not lost
    /// until the day is over).
    static func current(from days: Set<String>, today: Date = AppClock.today) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var cursor = today
        if !days.contains(cursor.dayKey) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = yesterday
            guard days.contains(cursor.dayKey) else { return 0 }
        }
        var count = 0
        while days.contains(cursor.dayKey) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    static func longest(from days: Set<String>) -> Int {
        guard !days.isEmpty else { return 0 }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var best = 0
        var run = 0
        var previous: Date?
        for key in days.sorted() {
            guard let date = key.dateFromDayKey else { continue }
            if let previous, let expected = calendar.date(byAdding: .day, value: 1, to: previous), calendar.isDate(date, inSameDayAs: expected) {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            previous = date
        }
        return best
    }
}

extension String {
    var dateFromDayKey: Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: self)
    }
}
