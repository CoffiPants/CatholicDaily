import SwiftUI
import SwiftData

struct BibleView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library

    private var strings: Strings { languageStore.strings }

    var body: some View {
        List {
            ForEach(Testament.allCases, id: \.self) { testament in
                Section {
                    ForEach(Canon.books.filter { $0.testament == testament }) { book in
                        NavigationLink {
                            ChapterGridView(book: book)
                        } label: {
                            row(book)
                        }
                    }
                } header: {
                    Text(testament.title(languageStore.language))
                        .sectionLabel()
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle(strings.bible)
        .navigationBarTitleDisplayMode(.large)
        .task(id: languageStore.language) {
            await library.loadAndWait(languageStore.language)
        }
    }

    private func row(_ book: BookInfo) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(book.name(languageStore.language))
                    .font(.system(.body, design: .serif))
                    .foregroundStyle(.primary)
                if languageStore.language != .en {
                    Text(book.en)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer(minLength: 0)
            let count = library.chapterCount(book: book.id, language: languageStore.language)
            if count > 0 {
                Text("\(count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 1)
    }
}

struct ChapterGridView: View {
    let book: BookInfo

    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library

    private var strings: Strings { languageStore.strings }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(1...max(1, count), id: \.self) { number in
                    NavigationLink {
                        ChapterReaderView(bookID: book.id, chapter: number)
                    } label: {
                        Text("\(number)")
                            .font(.system(.body, design: .serif))
                            .monospacedDigit()
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .navigationTitle(book.name(languageStore.language))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: languageStore.language) {
            await library.loadAndWait(languageStore.language)
        }
    }

    private var count: Int {
        library.chapterCount(book: book.id, language: languageStore.language)
    }
}
