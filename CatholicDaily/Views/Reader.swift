import SwiftUI
import SwiftData

/// Renders a passage with verse numbers and tap-to-highlight. Shared by the
/// Gospel tab and the reading detail screen.
struct PassageBody: View {
    let reference: ReadingReference

    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @AppStorage("readerTextSize") private var textSize: Double = 19

    @State private var sections: [PassageSection] = []
    @State private var loaded = false
    @State private var highlighters: [Int: VerseHighlighter] = [:]

    private var strings: Strings { languageStore.strings }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if sections.isEmpty {
                if loaded {
                    Text(strings.textUnavailable)
                        .font(.system(.body, design: .serif))
                        .foregroundStyle(.secondary)
                }
            } else {
                LazyVStack(alignment: .leading, spacing: sections.count > 1 ? 20 : 2) {
                    ForEach(sections) { section in
                        if sections.count > 1 {
                            Text("\(reference.book?.name(languageStore.language) ?? "") \(section.chapter)")
                                .sectionLabel()
                        }
                        ForEach(section.verses, id: \.0) { number, text in
                            if let highlighter = highlighters[section.chapter] {
                                VerseView(number: number, text: text, size: textSize, highlighter: highlighter)
                            }
                        }
                    }
                }
            }
        }
        .task(id: "\(languageStore.language.rawValue)-\(reference.raw)") {
            await load()
        }
    }

    private func load() async {
        guard let book = reference.book else {
            loaded = true
            return
        }
        await library.loadAndWait(languageStore.language)
        let language = languageStore.language

        var built: [PassageSection] = []
        var loadedHighlighters: [Int: VerseHighlighter] = [:]
        for (index, segment) in reference.segments.enumerated() {
            let chapter = reference.isPsalm
                ? PsalmNumbering.vulgateChapter(for: segment.chapter)
                : segment.chapter
            guard let result = library.verses(
                book: book.id,
                chapter: chapter,
                ranges: segment.ranges,
                language: language
            ) else { continue }

            built.append(PassageSection(id: index, chapter: chapter, verses: result.verses))
            let highlighter = VerseHighlighter()
            highlighter.load(bookID: book.id, chapter: chapter, context: context)
            loadedHighlighters[chapter] = highlighter
        }

        sections = built
        highlighters = loadedHighlighters
        Journal.markReadToday(in: context)
        loaded = true
    }
}

private struct PassageSection: Identifiable {
    let id: Int
    let chapter: Int
    let verses: [(Int, String)]
}

struct ReadingDetailView: View {
    let reference: ReadingReference
    let kind: ReadingKind

    @Environment(LanguageStore.self) private var languageStore
    @AppStorage("readerTextSize") private var textSize: Double = 19

    private var strings: Strings { languageStore.strings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heading
                PassageBody(reference: reference)
                if reference.isPsalm {
                    Text(strings.vulgateNote)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 40)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let book = reference.book {
                    NavigationLink {
                        ChapterReaderView(bookID: book.id, chapter: reference.targetChapter, focusVerse: reference.ranges.first?.lowerBound)
                    } label: {
                        Image(systemName: "book")
                    }
                    .accessibilityLabel(strings.chapter)
                }
            }
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(kind.title(strings)).sectionLabel()
            Text(reference.display(languageStore.language))
                .font(.system(size: 26, weight: .regular, design: .serif))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 2)
    }
}

struct ChapterReaderView: View {
    let bookID: String
    let chapter: Int
    var focusVerse: Int?

    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @AppStorage("readerTextSize") private var textSize: Double = 19

    @State private var highlighter = VerseHighlighter()
    @State private var verses: [String] = []
    @State private var editionTitle: String?

    private var strings: Strings { languageStore.strings }
    private var book: BookInfo? { Canon.book(id: bookID) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(verses.enumerated()), id: \.offset) { index, text in
                            VerseView(number: index + 1, text: text, size: textSize, highlighter: highlighter)
                                .id(index + 1)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onAppear {
                if let focusVerse {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        withAnimation { proxy.scrollTo(focusVerse, anchor: .center) }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(strings.sizeSmall) { textSize = 17 }
                    Button(strings.sizeMedium) { textSize = 20 }
                    Button(strings.sizeLarge) { textSize = 23 }
                } label: {
                    Image(systemName: "textformat.size")
                }
                .accessibilityLabel(strings.textSize)
            }
        }
        .task(id: languageStore.language) { await load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(book?.name(languageStore.language) ?? bookID)
                .sectionLabel()
            Text("\(strings.chapter) \(chapter)")
                .font(.system(size: 26, weight: .regular, design: .serif))
            if let editionTitle {
                Text(editionTitle)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.bottom, 4)
    }

    private func load() async {
        await library.loadAndWait(languageStore.language)
        if let content = library.chapter(book: bookID, chapter: chapter, language: languageStore.language) {
            verses = content.verses
            editionTitle = content.editionTitle
        } else {
            verses = []
            editionTitle = nil
        }
        highlighter.load(bookID: bookID, chapter: chapter, context: context)
        Journal.markReadToday(in: context)
    }
}
