import SwiftUI
import SwiftData

struct SavedView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @Query(sort: \Highlight.createdAt, order: .reverse) private var highlights: [Highlight]
    @Query(sort: \ReadingDay.dayKey) private var days: [ReadingDay]

    private var strings: Strings { languageStore.strings }

    private var streak: Int { Streak.current(from: Set(days.map(\.dayKey)), today: AppClock.today) }
    private var best: Int { Streak.longest(from: Set(days.map(\.dayKey))) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                streakCard
                highlightsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 40)
        }
        .navigationTitle(strings.saved)
        .navigationBarTitleDisplayMode(.large)
        .task(id: languageStore.language) {
            await library.loadAndWait(languageStore.language)
        }
    }

    private var streakCard: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(streak)")
                    .font(.system(size: 44, weight: .regular, design: .serif))
                    .monospacedDigit()
                Text(strings.streak)
                    .sectionLabel()
            }
            Divider().frame(height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(best)")
                    .font(.system(size: 22, weight: .regular, design: .serif))
                    .monospacedDigit()
                Text(strings.bestStreak)
                    .sectionLabel()
            }
            Spacer()
        }
        .padding(20)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(strings.highlights).sectionLabel()

            if highlights.isEmpty {
                Text(strings.noHighlights)
                    .font(.system(.footnote, design: .serif))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(highlights.enumerated()), id: \.element.persistentModelID) { index, highlight in
                        if index > 0 { Divider().padding(.leading, 30) }
                        row(highlight)
                    }
                }
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func row(_ highlight: Highlight) -> some View {
        let book = Canon.book(id: highlight.bookID)
        let reference = "\(book?.name(languageStore.language) ?? highlight.bookID) \(highlight.chapter):\(highlight.verse)"
        let snippet = library.chapter(book: highlight.bookID, chapter: highlight.chapter, language: languageStore.language)?
            .verses[safe: highlight.verse - 1] ?? ""

        return NavigationLink {
            ChapterReaderView(bookID: highlight.bookID, chapter: highlight.chapter, focusVerse: highlight.verse)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Circle()
                    .fill(highlight.colour.tint)
                    .frame(width: 8, height: 8)
                    .padding(.top, 6)
                VStack(alignment: .leading, spacing: 3) {
                    Text(reference)
                        .font(.system(.footnote, design: .serif, weight: .semibold))
                        .foregroundStyle(.primary)
                    if !snippet.isEmpty {
                        Text(snippet)
                            .font(.system(.footnote, design: .serif))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    if !highlight.note.isEmpty {
                        Text(highlight.note)
                            .font(.caption)
                            .italic()
                            .foregroundStyle(.tertiary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                context.delete(highlight)
                try? context.save()
            } label: {
                Label(strings.delete, systemImage: "trash")
            }
        }
        .swipeActions {
            Button(role: .destructive) {
                context.delete(highlight)
                try? context.save()
            } label: {
                Label(strings.delete, systemImage: "trash")
            }
        }
    }
}

/// Saved is no longer a tab; it opens from the bookmark button.
struct SavedSheet: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SavedView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(languageStore.strings.done) { dismiss() }
                    }
                }
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
