import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("readerTextSize") private var textSize: Double = 19

    @State private var confirmingClear = false

    private var strings: Strings { languageStore.strings }

    var body: some View {
        NavigationStack {
            Form {
                languageSection
                scriptureSection
                appearanceSection
                dataSection
                aboutSection
            }
            .navigationTitle(strings.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.done) { dismiss() }
                }
            }
            .task {
                for language in AppLanguage.allCases {
                    library.load(language)
                }
            }
            .confirmationDialog(strings.clearCache, isPresented: $confirmingClear, titleVisibility: .visible) {
                Button(strings.clearCache, role: .destructive) {
                    clearCalendar()
                }
                Button(strings.cancel, role: .cancel) {}
            }
        }
    }

    private var languageSection: some View {
        Section {
            ForEach(AppLanguage.allCases) { language in
                Button {
                    languageStore.language = language
                    Task { await library.loadAndWait(language) }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(language.endonym)
                                .foregroundStyle(.primary)
                            if language.englishName != language.endonym {
                                Text(language.englishName)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if languageStore.language == language {
                            Image(systemName: "checkmark")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tint)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text(strings.languageTitle)
        } footer: {
            Text(strings.canonNote)
        }
    }

    private var scriptureSection: some View {
        Section(strings.scriptureTitle) {
            ForEach(AppLanguage.allCases) { language in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(library.title(for: language))
                            .font(.system(.body, design: .serif))
                        Text(language.englishName)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if library.hasEdition(language) {
                        Text(strings.bundledEdition)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    } else {
                        ProgressView().controlSize(.mini)
                    }
                }
            }
        }
    }

    private var appearanceSection: some View {
        Section(strings.appearance) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(strings.textSize)
                    Spacer()
                    Text("\(Int(textSize)) pt")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $textSize, in: 15...26, step: 1)
            }
            .padding(.vertical, 2)
        }
    }

    private var dataSection: some View {
        Section(strings.dataTitle) {
            Button(strings.clearCache, role: .destructive) {
                confirmingClear = true
            }
        }
    }

    private var aboutSection: some View {
        Section(strings.about) {
            LabeledContent(strings.version, value: Bundle.main.appVersion)
            Link(destination: URL(string: "https://litcal.johnromanodorazio.com")!) {
                LabeledContent("LitCal", value: "liturgical calendar")
            }
            Link(destination: URL(string: "https://github.com/digitalhydra/Bible-DouayRheims")!) {
                LabeledContent("Douay-Rheims", value: "public domain")
            }
        }
    }

    private func clearCalendar() {
        try? context.delete(model: LiturgicalDay.self)
        try? context.delete(model: CachedYear.self)
        try? context.save()
        NotificationCenter.default.post(name: .calendarCacheCleared, object: nil)
    }
}

extension Bundle {
    var appVersion: String {
        let short = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }
}

extension Notification.Name {
    static let calendarCacheCleared = Notification.Name("CatholicDaily.calendarCacheCleared")
}
