import Foundation

struct StreakActivityText: Equatable {
    let title: String
    let message: String
    let dayCount: String
}

/// Copy for the Live Activity, shared by the app and the widget extension.
enum StreakActivityCopy {
    static func text(language: String, streak: Int) -> StreakActivityText {
        switch language {
        case "pl":
            return StreakActivityText(
                title: streak > 0 ? "Seria zagrożona" : "Zacznij serię",
                message: streak > 0
                    ? "Przeczytaj dzisiejszą Ewangelię przed północą, aby zachować serię."
                    : "Przeczytaj dzisiejszą Ewangelię przed północą, aby rozpocząć serię.",
                dayCount: streak > 0 ? (streak == 1 ? "1 dzień" : "\(streak) dni") : ""
            )
        case "uk":
            return StreakActivityText(
                title: streak > 0 ? "Серія під загрозою" : "Почніть серію",
                message: streak > 0
                    ? "Прочитайте сьогоднішнє Євангеліє до півночі, щоб зберегти серію."
                    : "Прочитайте сьогоднішнє Євангеліє до півночі, щоб почати серію.",
                dayCount: streak > 0 ? "\(streak) дн." : ""
            )
        default:
            return StreakActivityText(
                title: streak > 0 ? "Streak at risk" : "Start a streak",
                message: streak > 0
                    ? "Read today's Gospel before midnight to keep your streak."
                    : "Read today's Gospel before midnight to begin a streak.",
                dayCount: streak > 0 ? (streak == 1 ? "1 day" : "\(streak) days") : ""
            )
        }
    }
}
