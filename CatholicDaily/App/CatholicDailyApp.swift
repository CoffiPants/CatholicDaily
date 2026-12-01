import SwiftUI
import SwiftData

@main
struct CatholicDailyApp: App {
    @State private var languageStore = LanguageStore.shared
    @State private var library = ScriptureLibrary()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(languageStore)
                .environment(library)
                .task { library.warmUp() }
        }
        .modelContainer(AppStore.container)
    }
}

enum AppStore {
    static let schema = Schema([
        ReadingDay.self,
        Highlight.self,
        LiturgicalDay.self,
        CachedYear.self,
    ])

    static let container: ModelContainer = {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // A corrupt store should not brick the app: start clean.
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()
}

struct RootView: View {
    @Environment(LanguageStore.self) private var languageStore

    var body: some View {
        TabView {
            NavigationStack {
                TodayView()
            }
            .tabItem { Label(languageStore.strings.today, systemImage: "sun.max") }

            NavigationStack {
                BibleView()
            }
            .tabItem { Label(languageStore.strings.bible, systemImage: "book.closed") }

            NavigationStack {
                SavedView()
            }
            .tabItem { Label(languageStore.strings.saved, systemImage: "bookmark") }
        }
        .tint(.primary)
    }
}

extension View {
    /// Small-caps style label used across the app.
    func sectionLabel() -> some View {
        self
            .font(.system(.caption2, design: .default, weight: .semibold))
            .textCase(.uppercase)
            .tracking(1.4)
            .foregroundStyle(.secondary)
    }
}

extension AppLanguage {
    var displayTitle: String { endonym }
}
