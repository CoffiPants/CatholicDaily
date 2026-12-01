import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case en, pl, uk

    var id: String { rawValue }

    /// The name of the language written in that language.
    var endonym: String {
        switch self {
        case .en: "English"
        case .pl: "Polski"
        case .uk: "Українська"
        }
    }

    var englishName: String {
        switch self {
        case .en: "English"
        case .pl: "Polish"
        case .uk: "Ukrainian"
        }
    }

    var locale: Locale { Locale(identifier: code) }

    var code: String {
        switch self {
        case .en: "en"
        case .pl: "pl"
        case .uk: "uk"
        }
    }
}

enum Testament: String, CaseIterable {
    case old, new

    func title(_ language: AppLanguage) -> String {
        switch (self, language) {
        case (.old, .en): "Old Testament"
        case (.old, .pl): "Stary Testament"
        case (.old, .uk): "Старий Заповіт"
        case (.new, .en): "New Testament"
        case (.new, .pl): "Nowy Testament"
        case (.new, .uk): "Новий Заповіт"
        }
    }
}

/// The 73-book Catholic canon in Douay-Rheims order.
///
/// `id` matches the keys in the bundled scripture JSON. `aliases` cover the
/// modern book names used by the liturgical lectionary, so "1 Samuel" from the
/// API resolves to the volume Douay-Rheims labels "1 Kings".
struct BookInfo: Identifiable, Hashable {
    let id: String
    let order: Int
    let testament: Testament
    let en: String
    let pl: String
    let uk: String
    let aliases: [String]

    func name(_ language: AppLanguage) -> String {
        switch language {
        case .en: en
        case .pl: pl
        case .uk: uk
        }
    }
}

enum Canon {
    static let books: [BookInfo] = [
        BookInfo(id: "genesis", order: 1, testament: .old, en: "Genesis", pl: "Rodzaju", uk: "Буття",
                 aliases: ["genesis", "gen", "gn", "rodzaju", "buttia"]),
        BookInfo(id: "exodus", order: 2, testament: .old, en: "Exodus", pl: "Wyjścia", uk: "Вихід",
                 aliases: ["exodus", "exod", "ex", "wyjscia", "vyhid"]),
        BookInfo(id: "leviticus", order: 3, testament: .old, en: "Leviticus", pl: "Kapłańska", uk: "Левит",
                 aliases: ["leviticus", "lev", "lv", "kaplanska", "levit"]),
        BookInfo(id: "numbers", order: 4, testament: .old, en: "Numbers", pl: "Liczb", uk: "Числа",
                 aliases: ["numbers", "num", "nb", "liczb", "chysla"]),
        BookInfo(id: "deuteronomy", order: 5, testament: .old, en: "Deuteronomy", pl: "Powtórzonego Prawa", uk: "Повторення Закону",
                 aliases: ["deuteronomy", "deut", "dt", "powtorzonego prawa", "povtorennia zakonu"]),
        BookInfo(id: "josue", order: 6, testament: .old, en: "Josue", pl: "Jozuego", uk: "Ісуса Навина",
                 aliases: ["josue", "joshua", "joz", "jozuego", "isusa navyna"]),
        BookInfo(id: "judges", order: 7, testament: .old, en: "Judges", pl: "Sędziów", uk: "Суддів",
                 aliases: ["judges", "judg", "jg", "sedziow", "suddiv"]),
        BookInfo(id: "ruth", order: 8, testament: .old, en: "Ruth", pl: "Rut", uk: "Рут",
                 aliases: ["ruth", "rt", "rut"]),
        BookInfo(id: "1-kings", order: 9, testament: .old, en: "1 Kings", pl: "1 Samuela", uk: "1 Самуїлова",
                 aliases: ["1 samuel", "1 sam", "1 sm", "i samuel", "1 samuela", "1 samuilova"]),
        BookInfo(id: "2-kings", order: 10, testament: .old, en: "2 Kings", pl: "2 Samuela", uk: "2 Самуїлова",
                 aliases: ["2 samuel", "2 sam", "2 sm", "ii samuel", "2 samuela", "2 samuilova"]),
        BookInfo(id: "3-kings", order: 11, testament: .old, en: "3 Kings", pl: "1 Królewska", uk: "1 Царів",
                 aliases: ["1 kings", "1 kgs", "1 kg", "i kings", "1 krolewska", "1 tsariv"]),
        BookInfo(id: "4-kings", order: 12, testament: .old, en: "4 Kings", pl: "2 Królewska", uk: "2 Царів",
                 aliases: ["2 kings", "2 kgs", "2 kg", "ii kings", "2 krolewska", "2 tsariv"]),
        BookInfo(id: "1-paralipomenon", order: 13, testament: .old, en: "1 Paralipomenon", pl: "1 Kronik", uk: "1 Хронік",
                 aliases: ["1 chronicles", "1 chr", "1 ch", "1 kronik", "1 khronik"]),
        BookInfo(id: "2-paralipomenon", order: 14, testament: .old, en: "2 Paralipomenon", pl: "2 Kronik", uk: "2 Хронік",
                 aliases: ["2 chronicles", "2 chr", "2 ch", "2 kronik", "2 khronik"]),
        BookInfo(id: "1-esdras", order: 15, testament: .old, en: "1 Esdras", pl: "Ezdrasza", uk: "1 Ездри",
                 aliases: ["ezra", "1 esdras", "ezdrasza", "ezdri"]),
        BookInfo(id: "2-esdras", order: 16, testament: .old, en: "2 Esdras", pl: "Nehemiasza", uk: "Неемії",
                 aliases: ["nehemiah", "neh", "2 esdras", "nehemiasza", "neemii"]),
        BookInfo(id: "tobias", order: 17, testament: .old, en: "Tobias", pl: "Tobiasza", uk: "Товита",
                 aliases: ["tobit", "tobias", "tb", "tobiasza", "tovita"]),
        BookInfo(id: "judith", order: 18, testament: .old, en: "Judith", pl: "Judyty", uk: "Юдити",
                 aliases: ["judith", "jdt", "judyty", "iudyty"]),
        BookInfo(id: "esther", order: 19, testament: .old, en: "Esther", pl: "Estery", uk: "Естер",
                 aliases: ["esther", "esth", "est", "estery", "ester"]),
        BookInfo(id: "job", order: 20, testament: .old, en: "Job", pl: "Joba", uk: "Йова",
                 aliases: ["job", "jb", "joba", "iova"]),
        BookInfo(id: "psalms", order: 21, testament: .old, en: "Psalms", pl: "Psalmów", uk: "Псалми",
                 aliases: ["psalm", "psalms", "ps", "psalmow", "psalmy", "psalmy"]),
        BookInfo(id: "proverbs", order: 22, testament: .old, en: "Proverbs", pl: "Przysłów", uk: "Приповістей",
                 aliases: ["proverbs", "prov", "prv", "przyslow", "prypovistei"]),
        BookInfo(id: "ecclesiastes", order: 23, testament: .old, en: "Ecclesiastes", pl: "Koheleta", uk: "Еклезіяста",
                 aliases: ["ecclesiastes", "eccl", "qoheleth", "koheleta", "ekkleziasta"]),
        BookInfo(id: "canticles", order: 24, testament: .old, en: "Canticle of Canticles", pl: "Pieśń nad Pieśniami", uk: "Пісня над піснями",
                 aliases: ["song of songs", "song of solomon", "canticle of canticles", "canticles", "song", "piesn nad piesniami", "pisnia nad pisniamy"]),
        BookInfo(id: "wisdom", order: 25, testament: .old, en: "Wisdom", pl: "Mądrości", uk: "Мудрості",
                 aliases: ["wisdom", "wis", "madrosci", "mudrosti"]),
        BookInfo(id: "ecclesiasticus", order: 26, testament: .old, en: "Ecclesiasticus", pl: "Syracha", uk: "Сираха",
                 aliases: ["sirach", "ecclesiasticus", "sir", "ecclus", "syracha", "syrakha"]),
        BookInfo(id: "isaias", order: 27, testament: .old, en: "Isaias", pl: "Izajasza", uk: "Ісаї",
                 aliases: ["isaiah", "isaias", "isa", "izajasza", "isai"]),
        BookInfo(id: "jeremias", order: 28, testament: .old, en: "Jeremias", pl: "Jeremiasza", uk: "Єремії",
                 aliases: ["jeremiah", "jeremias", "jer", "jeremiasza", "yermii"]),
        BookInfo(id: "lamentations", order: 29, testament: .old, en: "Lamentations", pl: "Lamentacje", uk: "Плач Єремії",
                 aliases: ["lamentations", "lam", "lamentacje", "plach"]),
        BookInfo(id: "baruch", order: 30, testament: .old, en: "Baruch", pl: "Barucha", uk: "Варуха",
                 aliases: ["baruch", "bar", "barucha", "varukha"]),
        BookInfo(id: "ezechiel", order: 31, testament: .old, en: "Ezechiel", pl: "Ezechiela", uk: "Єзекіїля",
                 aliases: ["ezekiel", "ezechiel", "ezek", "ezechiela", "yezekiilia"]),
        BookInfo(id: "daniel", order: 32, testament: .old, en: "Daniel", pl: "Daniela", uk: "Даниїла",
                 aliases: ["daniel", "dan", "dn", "daniela", "danyila"]),
        BookInfo(id: "osee", order: 33, testament: .old, en: "Osee", pl: "Ozeasza", uk: "Осії",
                 aliases: ["hosea", "osee", "hos", "ozeasza", "osii"]),
        BookInfo(id: "joel", order: 34, testament: .old, en: "Joel", pl: "Joela", uk: "Йоіла",
                 aliases: ["joel", "jl", "joela", "ioila"]),
        BookInfo(id: "amos", order: 35, testament: .old, en: "Amos", pl: "Amosa", uk: "Амоса",
                 aliases: ["amos", "am", "amosa"]),
        BookInfo(id: "abdias", order: 36, testament: .old, en: "Abdias", pl: "Abdiasza", uk: "Авдія",
                 aliases: ["obadiah", "abdias", "obad", "abdiasza", "avdiia"]),
        BookInfo(id: "jonas", order: 37, testament: .old, en: "Jonas", pl: "Jonasza", uk: "Йони",
                 aliases: ["jonah", "jonas", "jon", "jonasza", "iony"]),
        BookInfo(id: "micheas", order: 38, testament: .old, en: "Micheas", pl: "Micheasza", uk: "Михея",
                 aliases: ["micah", "micheas", "mic", "micheasza", "mykheia"]),
        BookInfo(id: "nahum", order: 39, testament: .old, en: "Nahum", pl: "Nahuma", uk: "Наума",
                 aliases: ["nahum", "nah", "nahuma", "nauma"]),
        BookInfo(id: "habacuc", order: 40, testament: .old, en: "Habacuc", pl: "Habakuka", uk: "Авакума",
                 aliases: ["habakkuk", "habacuc", "hab", "habakuka", "avakuma"]),
        BookInfo(id: "sophonias", order: 41, testament: .old, en: "Sophonias", pl: "Sofoniasza", uk: "Софонії",
                 aliases: ["zephaniah", "sophonias", "zeph", "zep", "sofoniasza", "sofonii"]),
        BookInfo(id: "aggeus", order: 42, testament: .old, en: "Aggeus", pl: "Aggeusza", uk: "Огія",
                 aliases: ["haggai", "aggeus", "hag", "aggeusza", "ohiia"]),
        BookInfo(id: "zacharias", order: 43, testament: .old, en: "Zacharias", pl: "Zachariasza", uk: "Захарії",
                 aliases: ["zechariah", "zacharias", "zech", "zach", "zachariasza", "zakhariv"]),
        BookInfo(id: "malachias", order: 44, testament: .old, en: "Malachias", pl: "Malachiasza", uk: "Малахії",
                 aliases: ["malachi", "malachias", "mal", "malachiasza", "malakhii"]),
        BookInfo(id: "1-machabees", order: 45, testament: .old, en: "1 Machabees", pl: "1 Machabejska", uk: "1 Макавеїв",
                 aliases: ["1 maccabees", "1 machabees", "1 mc", "1 mch", "1 machabejska", "1 makaveiv"]),
        BookInfo(id: "2-machabees", order: 46, testament: .old, en: "2 Machabees", pl: "2 Machabejska", uk: "2 Макавеїв",
                 aliases: ["2 maccabees", "2 machabees", "2 mc", "2 mch", "2 machabejska", "2 makaveiv"]),
        BookInfo(id: "matthew", order: 47, testament: .new, en: "Matthew", pl: "Mateusza", uk: "Матвія",
                 aliases: ["matthew", "matt", "mt", "mateusza", "matviia"]),
        BookInfo(id: "mark", order: 48, testament: .new, en: "Mark", pl: "Marka", uk: "Марка",
                 aliases: ["mark", "mk", "mr", "marka"]),
        BookInfo(id: "luke", order: 49, testament: .new, en: "Luke", pl: "Łukasza", uk: "Луки",
                 aliases: ["luke", "lk", "lukasza", "luky"]),
        BookInfo(id: "john", order: 50, testament: .new, en: "John", pl: "Jana", uk: "Івана",
                 aliases: ["john", "jn", "joh", "jana", "ivana"]),
        BookInfo(id: "acts", order: 51, testament: .new, en: "Acts", pl: "Dziejów Apostolskich", uk: "Дії",
                 aliases: ["acts", "acts of the apostles", "ac", "dzialy", "dz", "dii"]),
        BookInfo(id: "romans", order: 52, testament: .new, en: "Romans", pl: "Rzymian", uk: "Римлян",
                 aliases: ["romans", "rom", "rzymian", "rymlyan"]),
        BookInfo(id: "1-corinthians", order: 53, testament: .new, en: "1 Corinthians", pl: "1 Koryntian", uk: "1 Коринтян",
                 aliases: ["1 corinthians", "1 cor", "1 co", "1 koryntian", "1 koryntyan"]),
        BookInfo(id: "2-corinthians", order: 54, testament: .new, en: "2 Corinthians", pl: "2 Koryntian", uk: "2 Коринтян",
                 aliases: ["2 corinthians", "2 cor", "2 co", "2 koryntian", "2 koryntyan"]),
        BookInfo(id: "galatians", order: 55, testament: .new, en: "Galatians", pl: "Galatów", uk: "Галатів",
                 aliases: ["galatians", "gal", "galatow", "halativ"]),
        BookInfo(id: "ephesians", order: 56, testament: .new, en: "Ephesians", pl: "Efezjan", uk: "Ефесян",
                 aliases: ["ephesians", "eph", "efezjan", "efesyan"]),
        BookInfo(id: "philippians", order: 57, testament: .new, en: "Philippians", pl: "Filipian", uk: "Филип'ян",
                 aliases: ["philippians", "phil", "filipian", "fylypian"]),
        BookInfo(id: "colossians", order: 58, testament: .new, en: "Colossians", pl: "Kolosan", uk: "Колосян",
                 aliases: ["colossians", "col", "kolosan", "kolosyan"]),
        BookInfo(id: "1-thessalonians", order: 59, testament: .new, en: "1 Thessalonians", pl: "1 Tesaloniczan", uk: "1 Солунян",
                 aliases: ["1 thessalonians", "1 thess", "1 th", "1 tesaloniczan", "1 solunyan"]),
        BookInfo(id: "2-thessalonians", order: 60, testament: .new, en: "2 Thessalonians", pl: "2 Tesaloniczan", uk: "2 Солунян",
                 aliases: ["2 thessalonians", "2 thess", "2 th", "2 tesaloniczan", "2 solunyan"]),
        BookInfo(id: "1-timothy", order: 61, testament: .new, en: "1 Timothy", pl: "1 Tymoteusza", uk: "1 Тимофія",
                 aliases: ["1 timothy", "1 tim", "1 tm", "1 tymoteusza", "1 tymofiia"]),
        BookInfo(id: "2-timothy", order: 62, testament: .new, en: "2 Timothy", pl: "2 Tymoteusza", uk: "2 Тимофія",
                 aliases: ["2 timothy", "2 tim", "2 tm", "2 tymoteusza", "2 tymofiia"]),
        BookInfo(id: "titus", order: 63, testament: .new, en: "Titus", pl: "Tytusa", uk: "Тита",
                 aliases: ["titus", "tit", "tytusa", "tyta"]),
        BookInfo(id: "philemon", order: 64, testament: .new, en: "Philemon", pl: "Filemona", uk: "Филимона",
                 aliases: ["philemon", "phlm", "filemona", "fylymona"]),
        BookInfo(id: "hebrews", order: 65, testament: .new, en: "Hebrews", pl: "Hebrajczyków", uk: "Євреїв",
                 aliases: ["hebrews", "heb", "hebrajczykow", "yevreiv"]),
        BookInfo(id: "james", order: 66, testament: .new, en: "James", pl: "Jakuba", uk: "Якова",
                 aliases: ["james", "jas", "jakuba", "yakova"]),
        BookInfo(id: "1-peter", order: 67, testament: .new, en: "1 Peter", pl: "1 Piotra", uk: "1 Петра",
                 aliases: ["1 peter", "1 pet", "1 pt", "1 piotra", "1 petra"]),
        BookInfo(id: "2-peter", order: 68, testament: .new, en: "2 Peter", pl: "2 Piotra", uk: "2 Петра",
                 aliases: ["2 peter", "2 pet", "2 pt", "2 piotra", "2 petra"]),
        BookInfo(id: "1-john", order: 69, testament: .new, en: "1 John", pl: "1 Jana", uk: "1 Івана",
                 aliases: ["1 john", "1 jn", "1 jana", "1 ivana"]),
        BookInfo(id: "2-john", order: 70, testament: .new, en: "2 John", pl: "2 Jana", uk: "2 Івана",
                 aliases: ["2 john", "2 jn", "2 jana", "2 ivana"]),
        BookInfo(id: "3-john", order: 71, testament: .new, en: "3 John", pl: "3 Jana", uk: "3 Івана",
                 aliases: ["3 john", "3 jn", "3 jana", "3 ivana"]),
        BookInfo(id: "jude", order: 72, testament: .new, en: "Jude", pl: "Judy", uk: "Юди",
                 aliases: ["jude", "jud", "judy", "iudy"]),
        BookInfo(id: "apocalypse", order: 73, testament: .new, en: "Apocalypse", pl: "Apokalipsa", uk: "Об'явлення",
                 aliases: ["revelation", "apocalypse", "rev", "apok", "objawienie", "obiavlennia"]),
    ]

    static func book(id: String) -> BookInfo? {
        byID[id]
    }

    static func book(alias: String) -> BookInfo? {
        byAlias[alias.folded] ?? byAlias[alias.normalizedBookPrefix.folded]
    }

    static let byID: [String: BookInfo] = Dictionary(uniqueKeysWithValues: books.map { ($0.id, $0) })

    static let byAlias: [String: BookInfo] = {
        var table: [String: BookInfo] = [:]
        for book in books {
            table[book.en.folded] = book
            table[book.id.replacingOccurrences(of: "-", with: " ").folded] = book
            for alias in book.aliases {
                table[alias.folded] = book
            }
        }
        return table
    }()
}

extension String {
    /// `1Cor` → `1 Cor`, so glued numerals still match.
    var normalizedBookPrefix: String {
        replacingOccurrences(of: #"^([1-4])(?=[A-Za-z])"#, with: "$1 ", options: .regularExpression)
    }

    /// Case- and diacritic-insensitive key for alias lookups.
    var folded: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: .whitespaces)
    }
}
