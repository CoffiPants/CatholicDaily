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
        let index = Dictionary(uniqueKeysWithValues: existing.map { ($0.dayKey, $0) })

        for entry in entries {
            if let day = index[entry.dayKey] {
                day.seasonRaw = entry.season
                day.colourRaw = entry.colour
                day.celebrationName = entry.name
                day.celebrationKey = entry.eventKey
                day.grade = entry.grade
                day.firstReading = entry.readings.firstReading
                day.responsorialPsalm = entry.readings.psalm
                day.secondReading = entry.readings.secondReading
                day.gospelAcclamation = entry.readings.acclamation
                day.gospel = entry.readings.gospel
                day.fetchedAt = fetchedAt
            } else {
                context.insert(LiturgicalDay(entry: entry, fetchedAt: fetchedAt))
            }
        }
        try? context.save()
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
        let key = Date.now.dayKey
        var descriptor = FetchDescriptor<LiturgicalDay>(predicate: #Predicate { $0.dayKey == key })
        descriptor.fetchLimit = 1
        if let existing = try? context.fetch(descriptor), !existing.isEmpty { return }

        guard let url = Bundle.main.url(forResource: "calendar", withExtension: "json", subdirectory: "Seed"),
              let data = try? Data(contentsOf: url),
              let seed = try? LiturgicalService.decodeSeed(data)
        else { return }

        CalendarCache.upsert(seed.entries, year: seed.year, fetchedAt: .distantPast, in: context)
    }
}
