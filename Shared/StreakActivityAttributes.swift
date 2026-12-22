import ActivityKit
import Foundation

/// The Live Activity shown between 20:00 and midnight when today's reading
/// has not been opened yet.
struct StreakActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var streak: Int
        var language: String
        var reminderStart: Date
        var dayEnd: Date
    }

    /// The calendar day (yyyy-MM-dd) this reminder belongs to.
    var dayKey: String
}
