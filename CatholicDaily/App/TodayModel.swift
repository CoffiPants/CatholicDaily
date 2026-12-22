import Foundation
import SwiftData
import Observation

@MainActor
@Observable
final class TodayModel {
    private(set) var entry: LiturgicalDay?
    private(set) var isRefreshing = false
    private(set) var lastError: String?
    private(set) var isLoaded = false
    private(set) var date = AppClock.today

    private var context: ModelContext?
    private let service = LiturgicalService()
    private let missal = DailyMissalService()
    private var lastAttempt: Date?
    private var fillAttempts: [String: Date] = [:]

    func attach(_ context: ModelContext) {
        self.context = context
    }

    var isLoadingFirstTime: Bool {
        entry == nil && isRefreshing
    }

    var isToday: Bool {
        AppClock.isToday(date)
    }

    func load(force: Bool = false) async {
        guard let context else { return }

        if !isLoaded {
            SeedLoader.importIfNeeded(into: context)
            isLoaded = true
        }
        entry = storedDay(date.dayKey, in: context)
        await fillReadingsIfNeeded()

        if !force, let entry, entry.fetchedAt.timeIntervalSinceNow > -6 * 3600 {
            return
        }
        if isRefreshing { return }
        if !force, let lastAttempt, lastAttempt.timeIntervalSinceNow > -30 {
            return
        }

        isRefreshing = true
        lastError = nil
        lastAttempt = .now
        defer { isRefreshing = false }

        let year = LiturgicalYear.containing(date)
        do {
            let entries = try await service.fetch(year: year)
            guard !entries.isEmpty else { throw URLError(.cannotParseResponse) }
            store(entries, year: year, in: context)
            entry = storedDay(date.dayKey, in: context)
            await fillReadingsIfNeeded()
        } catch {
            if entry == nil {
                lastError = (error as NSError).localizedDescription
            }
            // With a cached day already on screen, a failed refresh stays silent.
        }
    }

    /// Moves to another day. Cached days change instantly; a missing day asks
    /// the network for its liturgical year.
    func step(_ days: Int) async {
        guard let context,
              let next = Calendar.current.date(byAdding: .day, value: days, to: date)
        else { return }

        date = Calendar.current.startOfDay(for: next)
        entry = storedDay(date.dayKey, in: context)
        if entry == nil {
            await load(force: true)
        } else {
            await fillReadingsIfNeeded()
        }
    }

    func goToToday() async {
        date = AppClock.today
        entry = context.flatMap { storedDay(date.dayKey, in: $0) }
        await load()
    }

    /// LitCal has no Sunday or solemnity readings for the current year, so fill
    /// the day from the fallback lectionary once and cache the result.
    private func fillReadingsIfNeeded() async {
        guard let context, let day = entry, day.gospel.isEmpty else { return }
        if let attempt = fillAttempts[day.dayKey], attempt.timeIntervalSinceNow > -300 { return }
        fillAttempts[day.dayKey] = .now

        guard let readings = try? await missal.readings(for: date), !readings.gospel.isEmpty else { return }
        day.firstReading = readings.firstReading
        day.responsorialPsalm = readings.psalm
        day.secondReading = readings.secondReading
        day.gospelAcclamation = readings.acclamation
        day.gospel = readings.gospel
        try? context.save()
        // A swipe during the fetch must not pull the view back to this day.
        if entry?.dayKey == day.dayKey {
            entry = day
        }
    }

    private func storedDay(_ key: String, in context: ModelContext) -> LiturgicalDay? {
        let descriptor = FetchDescriptor<LiturgicalDay>(predicate: #Predicate { $0.dayKey == key })
        let matches = (try? context.fetch(descriptor)) ?? []
        return matches.first(where: { !$0.gospel.isEmpty }) ?? matches.first
    }

    private func store(_ entries: [LiturgicalEntry], year: Int, in context: ModelContext) {
        CalendarCache.upsert(entries, year: year, fetchedAt: .now, in: context)
        CalendarCache.markYear(year, fetchedAt: .now, in: context)
    }
}

/// Records that the user read something today, so the streak advances.
enum Journal {
    @MainActor
    static func markReadToday(in context: ModelContext) {
        let key = AppClock.today.dayKey
        var descriptor = FetchDescriptor<ReadingDay>(predicate: #Predicate { $0.dayKey == key })
        descriptor.fetchLimit = 1
        if (try? context.fetch(descriptor))?.isEmpty ?? true {
            context.insert(ReadingDay(dayKey: key))
            try? context.save()
        }
        StreakActivityController.shared.markReadToday(
            context: context,
            language: LanguageStore.shared.language
        )
    }
}
