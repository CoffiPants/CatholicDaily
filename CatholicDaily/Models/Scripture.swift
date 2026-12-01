import Foundation
import Observation

/// One translation. The JSON ships inside the app bundle:
/// `{ "id": "en", "title": "Douay-Rheims", "books": { "genesis": [["v1","v2"], …] } }`
struct ScriptureEdition: Decodable {
    let id: String
    let title: String
    let books: [String: [[String]]]
}

struct ChapterContent {
    let verses: [String]
    /// The edition actually used. Differs from the requested language when a
    /// book is missing from that edition (the deuterocanon in Polish/Ukrainian).
    let language: AppLanguage
    let editionTitle: String
}

@MainActor
@Observable
final class ScriptureLibrary {
    private var editions: [AppLanguage: ScriptureEdition] = [:]
    private var inFlight: [AppLanguage: Task<Void, Never>] = [:]

    /// Languages whose text is decoded and ready.
    private(set) var ready: Set<AppLanguage> = []

    func load(_ language: AppLanguage) {
        if editions[language] != nil || inFlight[language] != nil { return }
        inFlight[language] = Task { [weak self] in
            let edition = await Task.detached(priority: .userInitiated) {
                Self.decode(language)
            }.value
            guard let self else { return }
            if let edition { self.editions[language] = edition }
            self.ready.insert(language)
            self.inFlight[language] = nil
        }
    }

    func warmUp() {
        load(.en)
        Task { await loadAndWait(LanguageStore.shared.language) }
    }

    func loadAndWait(_ language: AppLanguage) async {
        if editions[language] != nil { return }
        load(language)
        await inFlight[language]?.value
    }

    nonisolated private static func decode(_ language: AppLanguage) -> ScriptureEdition? {
        guard let url = Bundle.main.url(forResource: language.code, withExtension: "json", subdirectory: "Scripture"),
              let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              let edition = try? JSONDecoder().decode(ScriptureEdition.self, from: data)
        else { return nil }
        return edition
    }

    var editionTitles: [AppLanguage: String] {
        editions.mapValues(\.title)
    }

    func title(for language: AppLanguage) -> String {
        editions[language]?.title ?? language.endonym
    }

    func hasEdition(_ language: AppLanguage) -> Bool {
        editions[language] != nil
    }

    func chapterCount(book id: String, language: AppLanguage) -> Int {
        for candidate in fallbackChain(for: language) {
            if let count = editions[candidate]?.books[id]?.count, count > 0 { return count }
        }
        return 0
    }

    /// Returns the chapter, falling back to another edition that carries the book.
    func chapter(book id: String, chapter index: Int, language: AppLanguage) -> ChapterContent? {
        for candidate in fallbackChain(for: language) {
            guard let book = editions[candidate]?.books[id], index >= 1, index <= book.count else { continue }
            return ChapterContent(
                verses: book[index - 1],
                language: candidate,
                editionTitle: editions[candidate]?.title ?? candidate.endonym
            )
        }
        return nil
    }

    /// The verses for a whole passage, in reading order.
    func verses(book id: String, chapter index: Int, ranges: [ClosedRange<Int>], language: AppLanguage) -> (verses: [(Int, String)], content: ChapterContent)? {
        guard let content = chapter(book: id, chapter: index, language: language) else { return nil }
        var output: [(Int, String)] = []
        let all = content.verses.indices.map { $0 + 1 }
        let selected: [Int] = ranges.isEmpty ? all : all.filter { number in
            ranges.contains { $0.contains(number) }
        }
        for number in selected where number <= content.verses.count {
            output.append((number, content.verses[number - 1]))
        }
        return output.isEmpty ? nil : (output, content)
    }

    private func fallbackChain(for language: AppLanguage) -> [AppLanguage] {
        language == .en ? [.en] : [language, .en]
    }

    private func books(for language: AppLanguage) -> [String: [[String]]]? {
        editions[language]?.books
    }
}

/// Douay-Rheims and the Vulgate number the psalms differently from the
/// modern lectionary. References from the API use modern numbering.
enum PsalmNumbering {
    static func vulgateChapter(for hebrew: Int) -> Int {
        switch hebrew {
        case 1...8: hebrew
        case 9, 10: 9
        case 11...113: hebrew - 1
        case 114, 115: 113
        case 116: 114
        case 117...146: hebrew - 1
        case 147: 146
        default: hebrew
        }
    }
}

/// Holds the user's language choice. `@AppStorage` keeps it across launches.
@MainActor
@Observable
final class LanguageStore {
    static let shared = LanguageStore()

    private let defaults: UserDefaults
    private static let key = "appLanguage"

    var language: AppLanguage {
        didSet {
            guard language != oldValue else { return }
            defaults.set(language.rawValue, forKey: Self.key)
            NotificationCenter.default.post(name: .languageChanged, object: nil)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let stored = defaults.string(forKey: Self.key), let language = AppLanguage(rawValue: stored) {
            self.language = language
        } else {
            self.language = AppLanguage(rawValue: Locale.preferredLanguages.first?.prefix(2).description ?? "en") ?? .en
        }
    }

    var strings: Strings { Strings(language: language) }

    var locale: Locale { language.locale }
}

extension Notification.Name {
    static let languageChanged = Notification.Name("CatholicDaily.languageChanged")
}
