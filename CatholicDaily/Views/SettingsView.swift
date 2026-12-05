import SwiftUI

struct SettingsView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @AppStorage("readerTextSize") private var textSize: Double = 19

    private var strings: Strings { languageStore.strings }

    var body: some View {
        NavigationStack {
            Form {
                languageSection
                appearanceSection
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

    private var aboutSection: some View {
        Section(strings.about) {
            LabeledContent(strings.version, value: Bundle.main.appVersion)
            ForEach(AppLanguage.allCases) { language in
                LabeledContent(library.title(for: language), value: language.endonym)
            }
            Link(destination: URL(string: "https://litcal.johnromanodorazio.com")!) {
                LabeledContent("LitCal", value: strings.liturgicalCalendar)
            }
            Link(destination: URL(string: "https://thedailymissal.com")!) {
                LabeledContent("The Daily Missal", value: strings.readingsFallback)
            }
            Link(destination: URL(string: "https://github.com/digitalhydra/Bible-DouayRheims")!) {
                LabeledContent("Douay-Rheims", value: strings.publicDomain)
            }
        }
    }
}

extension Bundle {
    var appVersion: String {
        let short = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }
}
