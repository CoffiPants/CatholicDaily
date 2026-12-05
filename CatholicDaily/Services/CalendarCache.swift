import Foundation
import SwiftData

/// Shared upsert for calendar days, used by the network path and the seed.
enum CalendarCache {
    @MainActor
    static func upsert(_ entries: [LiturgicalEntry], year: Int, fetchedAt: Date, in context: ModelContext) {
        let targetYear = year
        let existing = (try? context.fetch(FetchDescriptor<LiturgicalDay>(
            predicate: #Predicate { $0.liturgicalYear == targetYear }
        ))) ?? []
        let existingByDay = Dictionary(grouping: existing, by: \.dayKey)

        let incoming = Dictionary(grouping: entries, by: \.dayKey).compactMapValues(preferred)

        for entry in incoming.values {
            let candidates = existingByDay[entry.dayKey] ?? []
            if let day = candidates.first(where: { !$0.gospel.isEmpty }) ?? candidates.first {
                apply(entry, to: day, fetchedAt: fetchedAt)
                for duplicate in candidates where duplicate.persistentModelID != day.persistentModelID {
                    context.delete(duplicate)
                }
            } else {
                context.insert(LiturgicalDay(entry: entry, fetchedAt: fetchedAt))
            }
        }
        try? context.save()
    }

    /// LitCal lists an anticipated vigil Mass beside the day's own Mass, often
    /// with no readings of its own. The day's own celebration is the one to show.
    private static func preferred(from group: [LiturgicalEntry]) -> LiturgicalEntry? {
        let own = group.filter { !$0.eventKey.hasSuffix("_vigil") }
        return own.first(where: { !$0.readings.gospel.isEmpty })
            ?? own.first
            ?? group.first(where: { !$0.readings.gospel.isEmpty })
            ?? group.first
    }

    private static func apply(_ entry: LiturgicalEntry, to day: LiturgicalDay, fetchedAt: Date) {
        let sameCelebration = day.celebrationKey == entry.eventKey
        day.seasonRaw = entry.season
        day.colourRaw = entry.colour
        day.celebrationName = entry.name
        day.celebrationKey = entry.eventKey
        day.grade = entry.grade

        if !entry.readings.gospel.isEmpty || day.gospel.isEmpty {
            day.firstReading = entry.readings.firstReading
            day.responsorialPsalm = entry.readings.psalm
            day.secondReading = entry.readings.secondReading
            day.gospelAcclamation = entry.readings.acclamation
            day.gospel = entry.readings.gospel
        } else if !sameCelebration {
            // The stored readings belong to a different celebration, such as a
            // vigil that used to stand in for this day. Let the fallback refill.
            day.firstReading = ""
            day.responsorialPsalm = ""
            day.secondReading = ""
            day.gospelAcclamation = ""
            day.gospel = ""
        }
        day.fetchedAt = fetchedAt
    }

    @MainActor
    static func markYear(_ year: Int, fetchedAt: Date, in context: ModelContext) {
        if let cached = try? context.fetch(FetchDescriptor<CachedYear>(predicate: #Predicate { $0.year == year })).first {
            cached.fetchedAt = fetchedAt
        } else {
            context.insert(CachedYear(year: year, fetchedAt: fetchedAt))
        }
        try? context.save()
    }
}

/// The app ships one liturgical year of calendar data, so the Gospel and
/// Readings tabs have something to show before the first successful download.
enum SeedLoader {
    @MainActor
    static func importIfNeeded(into context: ModelContext) {
        let key = AppClock.today.dayKey
        let descriptor = FetchDescriptor<LiturgicalDay>(predicate: #Predicate { $0.dayKey == key })
        let existing = (try? context.fetch(descriptor)) ?? []
        if existing.contains(where: { !$0.gospel.isEmpty }) { return }

        guard let url = Bundle.main.url(forResource: "calendar", withExtension: "json", subdirectory: "Seed"),
              let data = try? Data(contentsOf: url),
              let seed = try? LiturgicalService.decodeSeed(data)
        else { return }

        CalendarCache.upsert(seed.entries, year: seed.year, fetchedAt: .distantPast, in: context)
    }
}
