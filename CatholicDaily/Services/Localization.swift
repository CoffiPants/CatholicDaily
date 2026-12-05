import Foundation

/// All interface copy lives here so the app has no dependency on the system
/// localization tables and can switch language in place, without a relaunch.
struct Strings {
    let language: AppLanguage

    private func t(_ en: String, _ pl: String, _ uk: String) -> String {
        switch language {
        case .en: en
        case .pl: pl
        case .uk: uk
        }
    }

    // Tabs
    var today: String { t("Today", "Dziś", "Сьогодні") }
    var bible: String { t("Bible", "Biblia", "Біблія") }
    var saved: String { t("Saved", "Zapisane", "Збережене") }
    var settings: String { t("Settings", "Ustawienia", "Налаштування") }

    // Reading section titles
    var firstReading: String { t("First reading", "Czytanie I", "Перше читання") }
    var psalm: String { t("Responsorial psalm", "Psalm responsoryjny", "Респонсорійний псалом") }
    var secondReading: String { t("Second reading", "Czytanie II", "Друге читання") }
    var acclamation: String { t("Gospel acclamation", "Aklamacja", "Спів перед Євангелієм") }
    var gospel: String { t("Gospel", "Ewangelia", "Євангеліє") }
    var readings: String { t("Readings", "Czytania", "Читання") }
    var readFullChapter: String { t("Read full chapter", "Cały rozdział", "Повний розділ") }
    var noSecondReading: String { t("A second reading is read on Sundays and solemnities.", "Drugie czytanie czytane jest w niedziele i uroczystości.", "Друге читання читається в неділі та урочистості.") }

    // Today
    var season: String { t("Season", "Okres liturgiczny", "Літургійний період") }
    var liturgicalColour: String { t("Liturgical colour", "Kolor liturgiczny", "Літургійний колір") }
    var read: String { t("Read", "Czytaj", "Читати") }
    var refresh: String { t("Refresh", "Odśwież", "Оновити") }
    var updatedJustNow: String { t("Updated just now", "Zaktualizowano teraz", "Щойно оновлено") }
    var offlineBadge: String { t("Offline", "Offline", "Офлайн") }
    var updated: String { t("Updated", "Zaktualizowano", "Оновлено") }
    var loading: String { t("Loading readings…", "Wczytywanie czytań…", "Завантаження читань…") }
    var unavailableTitle: String { t("Readings unavailable", "Czytania niedostępne", "Читання недоступні") }
    var unavailableBody: String {
        t("Connect to the internet once to cache the liturgical calendar. It stays available offline afterwards.",
          "Połącz się raz z internetem, aby zapisać kalendarz liturgiczny. Później działa bez sieci.",
          "Підключіться до інтернету один раз, щоб зберегти літургійний календар. Далі він працює офлайн.")
    }
    var retry: String { t("Try again", "Spróbuj ponownie", "Спробувати ще раз") }
    var noReadingsForDay: String {
        t("No readings for this day.",
          "Brak czytań na ten dzień.",
          "Немає читань на цей день.")
    }
    var readingsFallback: String {
        t("Readings fallback",
          "Czytania uzupełniające",
          "Резервні читання")
    }

    // Streak
    var streak: String { t("Streak", "Seria", "Серія") }
    var bestStreak: String { t("Best", "Rekord", "Рекорд") }
    func dayCount(_ n: Int) -> String {
        switch language {
        case .en: n == 1 ? "1 day" : "\(n) days"
        case .pl: n == 1 ? "1 dzień" : "\(n) dni"
        case .uk: "\(n) дн."
        }
    }
    var readToday: String { t("Read today", "Czytaj dziś", "Читати сьогодні") }
    var readTodayDone: String { t("Today is counted", "Dzień zaliczony", "День зараховано") }

    // Bible
    var chapter: String { t("Chapter", "Rozdział", "Розділ") }
    var oldTestament: String { t("Old Testament", "Stary Testament", "Старий Заповіт") }
    var newTestament: String { t("New Testament", "Nowy Testament", "Новий Заповіт") }
    var textUnavailable: String {
        t("This book is not part of this edition.",
          "Ta księga nie występuje w tym wydaniu.",
          "Ця книга відсутня в цьому виданні.")
    }
    var vulgateNote: String {
        t("Psalm numbering follows the Vulgate, as in the Douay-Rheims.",
          "Numeracja psalmów według Wulgaty, jak w Biblii Wujka.",
          "Нумерація псалмів за Вульгатою.")
    }
    var textSize: String { t("Text size", "Rozmiar tekstu", "Розмір тексту") }
    var sizeSmall: String { t("Small", "Mały", "Малий") }
    var sizeMedium: String { t("Medium", "Średni", "Середній") }
    var sizeLarge: String { t("Large", "Duży", "Великий") }

    // Highlights
    var highlights: String { t("Highlights", "Podkreślenia", "Виділення") }
    var noHighlights: String {
        t("Tap any verse to highlight it. Highlights are kept on this device.",
          "Dotknij wersetu, aby go podkreślić. Podkreślenia zostają na urządzeniu.",
          "Торкніться вірша, щоб виділити його. Виділення зберігаються на пристрої.")
    }
    var removeHighlight: String { t("Remove highlight", "Usuń podkreślenie", "Прибрати виділення") }
    var highlightWith: String { t("Highlight", "Podkreśl", "Виділити") }
    var note: String { t("Note", "Notatka", "Нотатка") }
    var notePlaceholder: String { t("Add a note", "Dodaj notatkę", "Додати нотатку") }
    var done: String { t("Done", "Gotowe", "Готово") }
    var cancel: String { t("Cancel", "Anuluj", "Скасувати") }
    var delete: String { t("Delete", "Usuń", "Видалити") }

    // Settings
    var languageTitle: String { t("Language", "Język", "Мова") }
    var appearance: String { t("Appearance", "Wygląd", "Вигляд") }
    var about: String { t("About", "O aplikacji", "Про застосунок") }
    var version: String { t("Version", "Wersja", "Версія") }
    var liturgicalCalendar: String { t("liturgical calendar", "kalendarz liturgiczny", "літургійний календар") }
    var publicDomain: String { t("public domain", "domena publiczna", "суспільне надбання") }
    var canonNote: String {
        t("The Polish and Ukrainian editions carry the 66-book canon. The deuterocanonical books are read from the Douay-Rheims.",
          "Wydania polskie i ukraińskie obejmują 66 ksiąg. Księgi deuterokanoniczne czytane są z Biblii Douay-Rheims.",
          "Польське й українське видання містять 66 книг. Друдевтероканонічні книги читаються з перекладу Дуе-Реймса.")
    }

    var languageName: String { language.endonym }

    // Seasons
    func seasonName(_ raw: String) -> String {
        switch raw.uppercased() {
        case "ADVENT": return t("Advent", "Adwent", "Адвент")
        case "CHRISTMAS": return t("Christmas Time", "Okres Bożego Narodzenia", "Різдвяний час")
        case "LENT": return t("Lent", "Wielki Post", "Великий піст")
        case "EASTER_TRIDUUM": return t("Easter Triduum", "Triduum Paschalne", "Пасхальне Тридення")
        case "EASTER": return t("Easter Time", "Okres Wielkanocny", "Великодній час")
        case "ORDINARY_TIME": return t("Ordinary Time", "Okres zwykły", "Звичайний час")
        default: return raw.capitalized
        }
    }

    func gradeName(_ raw: String) -> String {
        switch raw.lowercased() {
        case "solemnity": return t("Solemnity", "Uroczystość", "Урочистість")
        case "feast": return t("Feast", "Święto", "Свято")
        case "memorial": return t("Memorial", "Wspomnienie", "Спомин")
        case "optional memorial": return t("Optional memorial", "Wspomnienie dowolne", "Необов'язковий спомин")
        case "weekday": return t("Weekday", "Dzień powszedni", "Буденний день")
        default: return raw
        }
    }

    func colourName(_ raw: String) -> String {
        switch raw.lowercased() {
        case "purple", "violet": return t("Purple", "Fioletowy", "Фіолетовий")
        case "white": return t("White", "Biały", "Білий")
        case "red": return t("Red", "Czerwony", "Червоний")
        case "green": return t("Green", "Zielony", "Зелений")
        case "rose": return t("Rose", "Różowy", "Рожевий")
        default: return raw.capitalized
        }
    }

    func weekdayName(_ index: Int) -> String {
        let names: [String]
        switch language {
        case .en: names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        case .pl: names = ["Niedziela", "Poniedziałek", "Wtorek", "Środa", "Czwartek", "Piątek", "Sobota"]
        case .uk: names = ["Неділя", "Понеділок", "Вівторок", "Середа", "Четвер", "П'ятниця", "Субота"]
        }
        return names[max(0, min(6, index))]
    }

    /// Localizes the celebration title from the calendar API where a rule or a
    /// known key exists, and otherwise leaves the source name untouched.
    func celebration(_ name: String, key: String) -> String {
        if let translated = CelebrationNames.translate(key: key, language: language) {
            return translated
        }
        return name
    }
}

enum CelebrationNames {
    /// `OrdWeekday3Tuesday`, `AdventWeekday1Monday`, `LentWeekday2Friday` …
    static func translate(key: String, language: AppLanguage) -> String? {
        let parts = tokenize(key)
        guard let head = parts.first else { return nil }

        // Vigil Masses: Advent2_vigil, Christmas_vigil, ImmaculateConception_vigil …
        if key.hasSuffix("_vigil") {
            let baseKey = String(key.dropLast("_vigil".count))
            if let base = translate(key: baseKey, language: language) {
                switch language {
                case .en: return "\(base) (Vigil Mass)"
                case .pl: return "\(base) (Msza wigilijna)"
                case .uk: return "\(base) (Вігілійна Меса)"
                }
            }
        }

        func season(_ raw: String) -> String? {
            switch raw.lowercased() {
            case "advent": return language == .en ? "Advent" : (language == .pl ? "Adwentu" : "Адвенту")
            case "lent": return language == .en ? "Lent" : (language == .pl ? "Wielkiego Postu" : "Великого посту")
            case "easter": return language == .en ? "Easter" : (language == .pl ? "Wielkanocy" : "Великодня")
            case "ord": return language == .en ? "Ordinary Time" : (language == .pl ? "zwykłego" : "звичайного часу")
            default: return nil
            }
        }

        // Weekday ferias: OrdWeekday3Tuesday, AdventWeekday1Monday, …
        if head.hasSuffix("Weekday"), parts.count >= 3,
           let number = Int(parts[1]), let seasonName = season(String(head.dropLast(7))),
           let weekday = weekdayIndex(parts[2]) {
            let weekdayName = Strings(language: language).weekdayName(weekday)
            switch language {
            case .en:
                return "\(weekdayName) of the \(ordinal(number)) week of \(seasonName)"
            case .pl:
                return "\(weekdayName) \(roman(number)) tygodnia \(seasonName)"
            case .uk:
                return "\(weekdayName) \(roman(number)) тижня \(seasonName)"
            }
        }

        func sunday(_ number: Int, season raw: String) -> String {
            let key = raw.lowercased()
            let seasonName = season(raw) ?? raw.capitalized
            switch language {
            case .en:
                return key == "ord"
                    ? "\(ordinal(number)) Sunday in Ordinary Time"
                    : "\(ordinal(number)) Sunday of \(seasonName)"
            case .pl:
                return key == "ord"
                    ? "\(roman(number)) Niedziela zwykła"
                    : "\(roman(number)) Niedziela \(seasonName)"
            case .uk:
                return key == "ord"
                    ? "\(roman(number)) Неділя звичайного часу"
                    : "\(roman(number)) Неділя \(seasonName)"
            }
        }

        // Sundays: OrdSunday14, Advent1, Lent3, …
        if head.hasSuffix("Sunday"), parts.count >= 2, let number = Int(parts[1]) {
            return sunday(number, season: String(head.dropLast(6)))
        }

        // Advent1, Lent3, Christmas2 … (EasterN numbering differs, so keep the
        // source name for those.)
        if parts.count == 2, let number = Int(parts[1]),
           ["advent", "lent", "ord"].contains(head.lowercased()) {
            return sunday(number, season: head)
        }

        // Marial Saturday memorials: SatMemBVM1, …
        if head.hasPrefix("SatMemBVM") {
            switch language {
            case .en: return "Saturday Memorial of the Blessed Virgin Mary"
            case .pl: return "Sobota, wspomnienie Najświętszej Maryi Panny"
            case .uk: return "Субота, спомин Пресвятої Богородиці"
            }
        }

        // Late Advent weekdays: AdventWeekdayDec17, …
        if head.hasPrefix("AdventWeekdayDec"), let day = Int(parts.last ?? "") {
            switch language {
            case .en: return "December \(day)"
            case .pl: return "\(day) grudnia"
            case .uk: return "\(day) грудня"
            }
        }

        return Feasts.table[key]?[language]
    }

    /// `AdventWeekday1Tuesday` → ["AdventWeekday", "1", "Tuesday"]
    private static func tokenize(_ key: String) -> [String] {
        var parts: [String] = []
        var current = ""
        var currentIsNumber = false

        for character in key {
            if character == "_" {
                if !current.isEmpty { parts.append(current); current = "" }
                currentIsNumber = false
                continue
            }
            let isNumber = character.isNumber
            if !current.isEmpty && isNumber != currentIsNumber {
                parts.append(current)
                current = ""
            }
            current.append(character)
            currentIsNumber = isNumber
        }
        if !current.isEmpty { parts.append(current) }
        return parts
    }

    private static func weekdayIndex(_ token: String) -> Int? {
        switch token.lowercased() {
        case "sunday": 0
        case "monday": 1
        case "tuesday": 2
        case "wednesday": 3
        case "thursday": 4
        case "friday": 5
        case "saturday": 6
        default: nil
        }
    }

    private static func ordinal(_ n: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    private static func roman(_ n: Int) -> String {
        let values = [(1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"),
                      (90, "XC"), (50, "L"), (40, "XL"), (10, "X"), (9, "IX"),
                      (5, "V"), (4, "IV"), (1, "I")]
        var remainder = n
        var result = ""
        for (value, numeral) in values {
            while remainder >= value {
                result += numeral
                remainder -= value
            }
        }
        return result
    }
}

enum Feasts {
    static let table: [String: [AppLanguage: String]] = [
        "Christmas": [.en: "The Nativity of the Lord", .pl: "Narodzenie Pańskie", .uk: "Різдво Господнє"],
        "Epiphany": [.en: "The Epiphany of the Lord", .pl: "Objawienie Pańskie", .uk: "Богоявлення"],
        "BaptismOfTheLord": [.en: "The Baptism of the Lord", .pl: "Chrzest Pański", .uk: "Хрещення Господнє"],
        "AshWednesday": [.en: "Ash Wednesday", .pl: "Środa Popielcowa", .uk: "Попільна середа"],
        "HolyThursday": [.en: "Holy Thursday", .pl: "Wielki Czwartek", .uk: "Великий четвер"],
        "GoodFriday": [.en: "Good Friday", .pl: "Wielki Piątek", .uk: "Страсна п'ятниця"],
        "HolySaturday": [.en: "Holy Saturday", .pl: "Wielka Sobota", .uk: "Велика субота"],
        "Easter": [.en: "Easter Sunday", .pl: "Niedziela Wielkanocna", .uk: "Великдень"],
        "EasterVigil": [.en: "Easter Vigil", .pl: "Wigilia Paschalna", .uk: "Пасхальна вігілія"],
        "Ascension": [.en: "The Ascension of the Lord", .pl: "Wniebowstąpienie Pańskie", .uk: "Вознесіння Господнє"],
        "Pentecost": [.en: "Pentecost", .pl: "Zesłanie Ducha Świętego", .uk: "П'ятидесятниця"],
        "Trinity": [.en: "The Most Holy Trinity", .pl: "Trójca Święta", .uk: "Пресвята Трійця"],
        "CorpusChristi": [.en: "The Most Holy Body and Blood of Christ", .pl: "Ciało i Krew Pańska", .uk: "Тіло і Кров Христові"],
        "SacredHeart": [.en: "The Most Sacred Heart of Jesus", .pl: "Najświętsze Serce Pana Jezusa", .uk: "Пресвяте Серце Ісуса"],
        "ChristKing": [.en: "Our Lord Jesus Christ, King of the Universe", .pl: "Chrystusa Króla", .uk: "Христа Царя"],
        "MaryMotherOfGod": [.en: "Mary, the Holy Mother of God", .pl: "Świętej Bożej Rodzicielki Maryi", .uk: "Пресвятої Богородиці"],
        "ImmaculateConception": [.en: "The Immaculate Conception", .pl: "Niepokalane Poczęcie NMP", .uk: "Непорочне Зачаття"],
        "Assumption": [.en: "The Assumption of the Blessed Virgin Mary", .pl: "Wniebowzięcie NMP", .uk: "Успіння Пресвятої Богородиці"],
        "Annunciation": [.en: "The Annunciation", .pl: "Zwiastowanie Pańskie", .uk: "Благовіщення"],
        "Visitation": [.en: "The Visitation", .pl: "Nawiedzenie NMP", .uk: "Відвідин"],
        "Presentation": [.en: "The Presentation of the Lord", .pl: "Ofiarowanie Pańskie", .uk: "Стрітення"],
        "Joseph": [.en: "Saint Joseph, Spouse of Mary", .pl: "Świętego Józefa", .uk: "Святого Йосифа"],
        "JohnBaptist": [.en: "The Nativity of Saint John the Baptist", .pl: "Narodzenie św. Jana Chrzciciela", .uk: "Різдво Івана Хрестителя"],
        "PeterPaul": [.en: "Saints Peter and Paul", .pl: "Świętych Apostołów Piotra i Pawła", .uk: "Святих Петра і Павла"],
        "AllSaints": [.en: "All Saints", .pl: "Wszystkich Świętych", .uk: "Усіх Святих"],
        "AllSouls": [.en: "All Souls", .pl: "Wszystkich Wiernych Zmarłych", .uk: "Усіх померлих вірних"],
        "Transfiguration": [.en: "The Transfiguration of the Lord", .pl: "Przemienienie Pańskie", .uk: "Преображення Господнє"],
        "HolyFamily": [.en: "The Holy Family", .pl: "Świętej Rodziny", .uk: "Святої Родини"],
        "HolyName": [.en: "The Most Holy Name of Jesus", .pl: "Imienia Jezus", .uk: "Пресвятого Імені Ісуса"],
        "ExaltationCross": [.en: "The Exaltation of the Holy Cross", .pl: "Podwyższenia Krzyża Świętego", .uk: "Воздвиження Хреста"],
        "BaptismLord": [.en: "The Baptism of the Lord", .pl: "Chrzest Pański", .uk: "Хрещення Господнє"],
        "StAmbrose": [.en: "Saint Ambrose, Bishop and Doctor of the Church", .pl: "Święty Ambroży, biskup i doktor Kościoła", .uk: "Святий Амвросій, єпископ і вчитель Церкви"],
        "StFrancisXavier": [.en: "Saint Francis Xavier, Priest", .pl: "Święty Franciszek Ksawery, kapłan", .uk: "Святий Франциск Ксав'єр, священик"],
        "StJohnCross": [.en: "Saint John of the Cross, Priest and Doctor of the Church", .pl: "Święty Jan od Krzyża, kapłan i doktor Kościoła", .uk: "Святий Іван від Хреста, священик і вчитель Церкви"],
        "StStephenProtomartyr": [.en: "Saint Stephen, The First Martyr", .pl: "Święty Szczepan, pierwszy męczennik", .uk: "Святий Стефан, першомученик"],
        "HolyInnocents": [.en: "The Holy Innocents, Martyrs", .pl: "Święci Młodziankowie, męczennicy", .uk: "Святі немовлята, мученики"],
        "StSylvesterIPope": [.en: "Saint Sylvester I, Pope", .pl: "Święty Sylwester I, papież", .uk: "Святий Сильвестр I, папа"],
        "StsBasilGreg": [.en: "Saints Basil the Great and Gregory Nazianzen", .pl: "Święci Bazyli Wielki i Grzegorz z Nazjanzu", .uk: "Святі Василій Великий і Григорій Богослов"],
    ]
}
