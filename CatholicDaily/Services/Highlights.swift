import SwiftUI
import SwiftData

@MainActor
@Observable
final class VerseHighlighter {
    private(set) var byVerse: [Int: Highlight] = [:]
    private var context: ModelContext?
    private var bookID = ""
    private var chapter = 0

    func load(bookID: String, chapter: Int, context: ModelContext) {
        guard self.bookID != bookID || self.chapter != chapter || self.context == nil else { return }
        self.bookID = bookID
        self.chapter = chapter
        self.context = context
        refresh()
    }

    func refresh() {
        guard let context else { return }
        let book = bookID
        let number = chapter
        let descriptor = FetchDescriptor<Highlight>(
            predicate: #Predicate { $0.bookID == book && $0.chapter == number }
        )
        let matches = (try? context.fetch(descriptor)) ?? []
        byVerse = Dictionary(uniqueKeysWithValues: matches.map { ($0.verse, $0) })
    }

    func toggle(verse: Int, colour: HighlightColour? = nil) {
        if let existing = byVerse[verse] {
            if let colour, existing.colourRaw != colour.rawValue {
                existing.colourRaw = colour.rawValue
            } else {
                context?.delete(existing)
                byVerse[verse] = nil
                try? context?.save()
                return
            }
        } else {
            let highlight = Highlight(bookID: bookID, chapter: chapter, verse: verse, colourRaw: (colour ?? .amber).rawValue)
            context?.insert(highlight)
            byVerse[verse] = highlight
        }
        try? context?.save()
    }

    func note(_ verse: Int) -> Binding<String> {
        Binding(
            get: { [weak self] in self?.byVerse[verse]?.note ?? "" },
            set: { [weak self] value in
                guard let self else { return }
                if let existing = self.byVerse[verse] {
                    existing.note = value
                } else {
                    let highlight = Highlight(bookID: bookID, chapter: chapter, verse: verse, note: value)
                    context?.insert(highlight)
                    byVerse[verse] = highlight
                }
                try? context?.save()
            }
        )
    }
}

/// A single verse with its number, tap-to-highlight, and a colour menu.
struct VerseView: View {
    let number: Int
    let text: String
    let size: Double
    let highlighter: VerseHighlighter
    var showsNote: Bool = true

    @Environment(LanguageStore.self) private var languageStore
    @State private var showingNote = false

    private var highlight: Highlight? { highlighter.byVerse[number] }
    private var strings: Strings { languageStore.strings }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(number)")
                .font(.system(size: size * 0.62, weight: .semibold, design: .serif))
                .foregroundStyle(.tertiary)
                .monospacedDigit()
                .frame(minWidth: size * 0.75, alignment: .trailing)
            VStack(alignment: .leading, spacing: 5) {
                Text(text)
                    .font(.system(size: size, design: .serif))
                    .lineSpacing(size * 0.42)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let highlight, !highlight.note.isEmpty {
                    Text(highlight.note)
                        .font(.system(.caption, design: .serif))
                        .italic()
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background {
            if let highlight {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(highlight.colour.tint.opacity(0.26))
                    .padding(.horizontal, -2)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeOut(duration: 0.18)) {
                highlighter.toggle(verse: number)
            }
        }
        .contextMenu {
            ForEach(HighlightColour.allCases) { colour in
                Button {
                    highlighter.toggle(verse: number, colour: colour)
                } label: {
                    Label(colour.name(languageStore.language), systemImage: "circle.fill")
                }
            }
            if showsNote {
                Button {
                    showingNote = true
                } label: {
                    Label(strings.note, systemImage: "text.bubble")
                }
            }
            if highlight != nil {
                Button(role: .destructive) {
                    highlighter.toggle(verse: number)
                } label: {
                    Label(strings.removeHighlight, systemImage: "eraser")
                }
            }
        }
        .sheet(isPresented: $showingNote) {
            NavigationStack {
                Form {
                    TextField(strings.notePlaceholder, text: highlighter.note(number), axis: .vertical)
                        .lineLimit(4...)
                }
                .navigationTitle(strings.note)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(strings.done) { showingNote = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

extension HighlightColour {
    var tint: Color {
        switch self {
        case .amber: Color(red: 0.85, green: 0.65, blue: 0.24)
        case .sage: Color(red: 0.44, green: 0.58, blue: 0.42)
        case .sky: Color(red: 0.40, green: 0.58, blue: 0.76)
        case .rose: Color(red: 0.80, green: 0.45, blue: 0.50)
        case .lilac: Color(red: 0.55, green: 0.47, blue: 0.72)
        }
    }
}
