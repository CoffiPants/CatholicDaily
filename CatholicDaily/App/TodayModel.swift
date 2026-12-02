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
    private(set) var date = Calendar.current.startOfDay(for: .now)

    private var context: ModelContext?
    private let service = LiturgicalService()
    private var lastAttempt: Date?

    func attach(_ context: ModelContext) {
        self.context = context
    }

    var isLoadingFirstTime: Bool {
        entry == nil && isRefreshing
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }

    func load(force: Bool = false) async {
        guard let context else { return }

        if !isLoaded {
            SeedLoader.importIfNeeded(into: context)
            isLoaded = true
        }
        entry = storedDay(date.dayKey, in: context)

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
        }
    }

    func goToToday() async {
        date = Calendar.current.startOfDay(for: .now)
        entry = context.flatMap { storedDay(date.dayKey, in: $0) }
        await load()
    }

    private func storedDay(_ key: String, in context: ModelContext) -> LiturgicalDay? {
        var descriptor = FetchDescriptor<LiturgicalDay>(predicate: #Predicate { $0.dayKey == key })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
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
        let key = Date.now.dayKey
        var descriptor = FetchDescriptor<ReadingDay>(predicate: #Predicate { $0.dayKey == key })
        descriptor.fetchLimit = 1
        if (try? context.fetch(descriptor))?.isEmpty ?? true {
            context.insert(ReadingDay(dayKey: key))
            try? context.save()
        }
    }
}
