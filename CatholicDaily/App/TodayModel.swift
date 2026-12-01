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

    private var context: ModelContext?
    private let service = LiturgicalService()

    func attach(_ context: ModelContext) {
        self.context = context
    }

    var isLoadingFirstTime: Bool {
        entry == nil && isRefreshing
    }

    func load(force: Bool = false) async {
        guard let context else { return }
        let key = Date.now.dayKey

        if !isLoaded {
            SeedLoader.importIfNeeded(into: context)
            entry = storedDay(key, in: context)
            isLoaded = true
        }

        if !force, let entry, entry.fetchedAt.timeIntervalSinceNow > -6 * 3600 {
            return
        }
        if isRefreshing { return }

        isRefreshing = true
        lastError = nil
        defer { isRefreshing = false }

        let year = LiturgicalYear.containing(.now)
        do {
            let entries = try await service.fetch(year: year)
            guard !entries.isEmpty else { throw URLError(.cannotParseResponse) }
            store(entries, year: year, in: context)
            entry = storedDay(key, in: context) ?? entry
        } catch {
            if entry == nil {
                lastError = (error as NSError).localizedDescription
            }
            // With a cached day already on screen, a failed refresh stays silent.
        }
    }

    /// Drops the in-memory day so a cleared store does not keep feeding the view.
    func invalidate() {
        entry = nil
        isLoaded = false
        lastError = nil
    }

    func clearCache() {
        guard let context else { return }
        try? context.delete(model: LiturgicalDay.self)
        try? context.delete(model: CachedYear.self)
        try? context.save()
        entry = nil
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
