import SwiftUI
import SwiftData

@main
struct CatholicDailyApp: App {
    @State private var languageStore = LanguageStore.shared
    @State private var library = ScriptureLibrary()
    @State private var router = AppRouter()
    @State private var todayModel = TodayModel()

    init() {
        StreakActivityController.registerBackgroundTasks()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(languageStore)
                .environment(library)
                .environment(router)
                .environment(todayModel)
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
    @Environment(AppRouter.self) private var router
    @Environment(TodayModel.self) private var todayModel
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @State private var attached = false
    @State private var meditationLogger = MeditationLogger()

    var body: some View {
        @Bindable var router = router

        TabView(selection: $router.tab) {
            NavigationStack {
                GospelView()
            }
            .tag(AppRouter.Tab.gospel)
            .tabItem { Label(languageStore.strings.gospel, systemImage: "book.pages") }

            NavigationStack {
                BibleView()
            }
            .tag(AppRouter.Tab.bible)
            .tabItem { Label(languageStore.strings.bible, systemImage: "book.closed") }

            NavigationStack {
                ReadingsView()
            }
            .tag(AppRouter.Tab.readings)
            .tabItem { Label(languageStore.strings.readings, systemImage: "doc.text") }
        }
        .tint(.primary)
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                meditationLogger.appDidBecomeActive()
                StreakActivityController.shared.appDidBecomeActive(context: context, language: languageStore.language)
            case .background:
                meditationLogger.appDidResignActive()
                StreakActivityController.shared.appDidEnterBackground(context: context, language: languageStore.language)
            case .inactive:
                break
            @unknown default:
                break
            }
        }
        .onChange(of: languageStore.language) { _, language in
            StreakActivityController.shared.languageDidChange(context: context, language: language)
        }
        .task {
            if !attached {
                todayModel.attach(context)
                attached = true
            }
            await todayModel.load()
        }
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
