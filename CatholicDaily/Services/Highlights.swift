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

    /// Applies a colour without toggling an existing highlight off.
    func set(verse: Int, colour: HighlightColour) {
        if let existing = byVerse[verse] {
            existing.colourRaw = colour.rawValue
        } else {
            let highlight = Highlight(bookID: bookID, chapter: chapter, verse: verse, colourRaw: colour.rawValue)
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

/// A single verse with its number, tap-to-highlight, and a long-press colour
/// palette that shows the actual highlight colours.
struct VerseView: View {
    let number: Int
    let text: String
    let size: Double
    let highlighter: VerseHighlighter
    var showsNote: Bool = true

    @Environment(LanguageStore.self) private var languageStore
    @State private var showingNote = false
    @State private var showingPalette = false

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
        .gesture(
            ExclusiveGesture(
                LongPressGesture(minimumDuration: 0.35),
                TapGesture()
            )
            .onEnded { value in
                switch value {
                case .first:
                    showingPalette = true
                case .second:
                    withAnimation(.easeOut(duration: 0.18)) {
                        highlighter.toggle(verse: number)
                    }
                }
            }
        )
        .accessibilityAction(named: Text(strings.highlightWith)) {
            showingPalette = true
        }
        .sheet(isPresented: $showingPalette) {
            HighlightPalette(
                current: highlight?.colour,
                hasHighlight: highlight != nil,
                canNote: showsNote,
                onPick: { colour in
                    highlighter.set(verse: number, colour: colour)
                },
                onNote: { showingNote = true },
                onRemove: {
                    if highlight != nil {
                        highlighter.toggle(verse: number)
                    }
                }
            )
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

/// Compact colour picker. Unlike a context menu, this renders the real tints.
private struct HighlightPalette: View {
    let current: HighlightColour?
    let hasHighlight: Bool
    let canNote: Bool
    let onPick: (HighlightColour) -> Void
    let onNote: () -> Void
    let onRemove: () -> Void

    @Environment(LanguageStore.self) private var languageStore
    @Environment(\.dismiss) private var dismiss

    private var strings: Strings { languageStore.strings }

    var body: some View {
        VStack(spacing: 22) {
            HStack(spacing: 16) {
                ForEach(HighlightColour.allCases) { colour in
                    Button {
                        onPick(colour)
                        dismiss()
                    } label: {
                        Circle()
                            .fill(colour.tint)
                            .frame(width: 40, height: 40)
                            .overlay {
                                if colour == current {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.white)
                                        .shadow(radius: 1)
                                }
                            }
                            .overlay {
                                Circle()
                                    .strokeBorder(
                                        .primary.opacity(colour == current ? 0.55 : 0.08),
                                        lineWidth: colour == current ? 2 : 1
                                    )
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(colour.name(languageStore.language))
                    .accessibilityAddTraits(colour == current ? [.isSelected] : [])
                }
            }
            .padding(.top, 24)

            HStack(spacing: 22) {
                if canNote {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            onNote()
                        }
                    } label: {
                        Label(strings.note, systemImage: "text.bubble")
                    }
                }
                if hasHighlight {
                    Button(role: .destructive) {
                        onRemove()
                        dismiss()
                    } label: {
                        Label(strings.removeHighlight, systemImage: "eraser")
                    }
                }
            }
            .font(.footnote)

            Spacer(minLength: 0)
        }
        .presentationDetents([.height(190)])
        .presentationDragIndicator(.visible)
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
