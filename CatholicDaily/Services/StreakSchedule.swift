import Foundation

/// The evening window for the streak reminder: 20:00 through midnight.
enum StreakSchedule {
    static let startHour = 20

    static func reminderStart(for day: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: day)
        return calendar.date(byAdding: .hour, value: startHour, to: start) ?? start
    }

    static func dayEnd(for day: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: day)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? start
    }

    static func isReminderWindow(_ date: Date, calendar: Calendar = .current) -> Bool {
        date >= reminderStart(for: date, calendar: calendar)
            && date < dayEnd(for: date, calendar: calendar)
    }

    static func nextReminderStart(after date: Date, calendar: Calendar = .current) -> Date {
        let start = reminderStart(for: date, calendar: calendar)
        if date < start { return start }
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date
        return reminderStart(for: tomorrow, calendar: calendar)
    }

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
