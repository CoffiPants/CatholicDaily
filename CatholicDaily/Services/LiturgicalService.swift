import Foundation
import SwiftData

/// A parsed lectionary reference such as `Isaiah 11:1-10` or
/// `Psalm 72:1-2, 7-8, 12-13, 17`.
struct ReadingReference: Identifiable, Hashable {
    let id = UUID()
    let raw: String
    let book: BookInfo?
    /// A reading can cross a chapter boundary, such as Matthew 9:35–38; 10:1, 5a, 6–8.
    let segments: [Segment]

    struct Segment: Hashable {
        let chapter: Int
        let ranges: [ClosedRange<Int>]
    }

    /// The first chapter, kept for callers that open a single chapter.
    var chapter: Int { segments.first?.chapter ?? 1 }
    var ranges: [ClosedRange<Int>] { segments.first?.ranges ?? [] }

    var isPsalm: Bool { book?.id == "psalms" }

    /// The chapter to open in the bundled text, adjusting Vulgate psalm numbers.
    var targetChapter: Int {
        isPsalm ? PsalmNumbering.vulgateChapter(for: chapter) : chapter
    }

    func display(_ language: AppLanguage) -> String {
        guard let book else { return raw }
        return segments.enumerated().map { index, segment in
            var text = index == 0
                ? "\(book.name(language)) \(segment.chapter)"
                : "\(segment.chapter)"
            if !segment.ranges.isEmpty {
                text += ":" + Self.format(segment.ranges)
            }
            return text
        }.joined(separator: "; ")
    }

    func shortDisplay(_ language: AppLanguage) -> String {
        guard let book else { return raw }
        return book.name(language)
    }

    static func format(_ ranges: [ClosedRange<Int>]) -> String {
        ranges.map { range in
            if range.upperBound == Int.max { return "\(range.lowerBound)" }
            return range.lowerBound == range.upperBound
                ? "\(range.lowerBound)"
                : "\(range.lowerBound)–\(range.upperBound)"
        }.joined(separator: ", ")
    }

    static func parse(_ text: String) -> ReadingReference? {
        var working = text
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // The lectionary offers alternatives with a pipe; show the first.
        if let bar = working.firstIndex(of: "|") {
            working = String(working[..<bar]).trimmingCharacters(in: .whitespaces)
        }
        for prefix in ["Cf.", "cf.", "See ", "see "] where working.hasPrefix(prefix) {
            working = String(working.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
        }
        guard !working.isEmpty else { return nil }

        let pattern = #"^([1-4]?\s*[^\d]+?)\s+(\d+)\s*(?::\s*(.+))?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: working, range: NSRange(working.startIndex..., in: working)),
              let bookRange = Range(match.range(at: 1), in: working),
              let chapterRange = Range(match.range(at: 2), in: working)
        else { return nil }

        let bookName = String(working[bookRange]).trimmingCharacters(in: .whitespaces)
        guard let chapter = Int(working[chapterRange]) else { return nil }
        let book = Canon.book(alias: bookName.folded)
            ?? Canon.book(alias: Self.normalized(bookName).folded)

        let tail = match.range(at: 3).location != NSNotFound
            ? String(working[Range(match.range(at: 3), in: working)!])
            : ""
        let body = tail.isEmpty ? "\(chapter)" : "\(chapter):\(tail)"
        let segments = parseSegments(body)
        return ReadingReference(
            raw: text,
            book: book,
            segments: segments.isEmpty ? [Segment(chapter: chapter, ranges: [])] : segments
        )
    }

    /// Parses `9:35-38;10:1, 5a, 6-8` and `14:1—15:47`.
    private static func parseSegments(_ body: String) -> [Segment] {
        body.split(separator: ";").flatMap { parseSegment(String($0)) }
    }

    private static func parseSegment(_ part: String) -> [Segment] {
        let trimmed = part.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }

        // A cross-chapter range runs from a verse to the end of that chapter,
        // then from the start of the next chapter through the cited verse.
        let pattern = #"^(\d+)\s*:\s*(\d+)\s*[—–-]\s*(\d+)\s*:\s*(.+)$"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
           let first = Range(match.range(at: 1), in: trimmed),
           let start = Range(match.range(at: 2), in: trimmed),
           let second = Range(match.range(at: 3), in: trimmed),
           let rest = Range(match.range(at: 4), in: trimmed),
           let firstChapter = Int(trimmed[first]),
           let startVerse = Int(trimmed[start]),
           let secondChapter = Int(trimmed[second]) {
            var nextRanges = parseVerses(String(trimmed[rest]))
            if let first = nextRanges.first {
                // The cited verse is the end of a run from the chapter start.
                if first.lowerBound > 1 {
                    nextRanges[0] = 1...first.upperBound
                }
            } else {
                nextRanges = [1...1]
            }
            return [
                Segment(chapter: firstChapter, ranges: [startVerse...Int.max]),
                Segment(chapter: secondChapter, ranges: nextRanges),
            ]
        }

        let pieces = trimmed.split(separator: ":", maxSplits: 1)
        if pieces.count == 2, let chapter = Int(pieces[0].trimmingCharacters(in: .whitespaces)) {
            return [Segment(chapter: chapter, ranges: parseVerses(String(pieces[1])))]
        }
        if let chapter = Int(trimmed) {
            return [Segment(chapter: chapter, ranges: [])]
        }
        return []
    }

    /// `1Cor` → `1 Cor`, and letters glued to verse numbers (`2a`) dropped.
    private static func normalized(_ name: String) -> String {
        name.replacingOccurrences(of: #"^([1-4])(?=[A-Za-z])"#, with: "$1 ", options: .regularExpression)
    }

    private static func parseVerses(_ text: String) -> [ClosedRange<Int>] {
        let cleaned = text.replacingOccurrences(of: #"[a-zA-Z]"#, with: "", options: .regularExpression)
        let tokens = cleaned.split(whereSeparator: { ",;.".contains($0) })
        var ranges: [ClosedRange<Int>] = []
        for token in tokens {
            let numbers = token.split(whereSeparator: { "-–—".contains($0) })
                .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if numbers.count == 2, numbers[0] <= numbers[1] {
                ranges.append(numbers[0]...numbers[1])
            } else if let single = numbers.first {
                ranges.append(single...single)
            }
        }
        return ranges
    }
}

enum LiturgicalYear {
    /// The calendar API labels a year by the year it ends in, so December
    /// belongs to the following liturgical year.
    static func containing(_ date: Date, calendar: Calendar = .current) -> Int {
        let year = calendar.component(.year, from: date)
        let components = DateComponents(year: year, month: 11, day: 27)
        guard var start = calendar.date(from: components) else { return year }
        while calendar.component(.weekday, from: start) != 1 {
            guard let next = calendar.date(byAdding: .day, value: 1, to: start) else { return year }
            start = next
        }
        return date >= calendar.startOfDay(for: start) ? year + 1 : year
    }
}

actor LiturgicalService {
    private let session: URLSession
    private let base = "https://litcal.johnromanodorazio.com/api/dev/calendar"

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetch(year: Int) async throws -> [LiturgicalEntry] {
        guard var components = URLComponents(string: base) else { throw URLError(.badURL) }
        components.queryItems = [
            URLQueryItem(name: "year", value: String(year)),
            URLQueryItem(name: "locale", value: "en"),
        ]
        guard let url = components.url else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.cachePolicy = .reloadRevalidatingCacheData

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try Self.decode(data, year: year)
    }

    /// Split out so the calendar payload can be checked without a network.
    static func decode(_ data: Data, year: Int) throws -> [LiturgicalEntry] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let payload = try decoder.decode(Payload.self, from: data)
        return payload.litcal.map { $0.entry(liturgicalYear: year) }
    }

    /// The bundled fallback calendar names its own year.
    static func decodeSeed(_ data: Data) throws -> (year: Int, entries: [LiturgicalEntry]) {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let payload = try decoder.decode(Payload.self, from: data)
        let year = payload.settings?.year ?? LiturgicalYear.containing(.now)
        return (year, payload.litcal.map { $0.entry(liturgicalYear: year) })
    }

    struct Payload: Decodable {
        let litcal: [Day]
        let settings: Settings?

        struct Settings: Decodable {
            let year: Int
        }

        struct Day: Decodable {
            let eventKey: String
            let name: String
            let color: [String]?
            let gradeLcl: String?
            let date: String
            let readings: Readings?
            let liturgicalSeason: String?
        }

        /// Some entries carry `"readings": ""` instead of an object.
        struct Readings: Decodable {
            var firstReading: String?
            var responsorialPsalm: String?
            var secondReading: String?
            var gospelAcclamation: String?
            var gospel: String?

            private enum CodingKeys: String, CodingKey {
                case firstReading, responsorialPsalm, secondReading, gospelAcclamation, gospel
            }

            init(from decoder: Decoder) throws {
                let single = try decoder.singleValueContainer()
                if (try? single.decode(String.self)) != nil { return }
                let container = try decoder.container(keyedBy: CodingKeys.self)
                firstReading = try container.decodeIfPresent(String.self, forKey: .firstReading)
                responsorialPsalm = try container.decodeIfPresent(String.self, forKey: .responsorialPsalm)
                secondReading = try container.decodeIfPresent(String.self, forKey: .secondReading)
                gospelAcclamation = try container.decodeIfPresent(String.self, forKey: .gospelAcclamation)
                gospel = try container.decodeIfPresent(String.self, forKey: .gospel)
            }
        }
    }
}

extension LiturgicalService.Payload.Day {
    func entry(liturgicalYear: Int) -> LiturgicalEntry {
        LiturgicalEntry(
            dayKey: String(date.prefix(10)),
            season: liturgicalSeason ?? "ORDINARY_TIME",
            colour: color?.first ?? "green",
            name: name,
            eventKey: eventKey,
            grade: gradeLcl ?? "",
            readings: .init(
                firstReading: readings?.firstReading ?? "",
                psalm: readings?.responsorialPsalm ?? "",
                secondReading: readings?.secondReading ?? "",
                acclamation: readings?.gospelAcclamation ?? "",
                gospel: readings?.gospel ?? ""
            ),
            liturgicalYear: liturgicalYear
        )
    }
}
