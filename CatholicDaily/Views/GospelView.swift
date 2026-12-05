import SwiftUI
import SwiftData

/// The launch screen: the selected day's Gospel, already open. The reading
/// list lives one tab to the right, the liturgical day sits below the text.
struct GospelView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(TodayModel.self) private var model
    @Environment(AppRouter.self) private var router

    @State private var showingSettings = false
    @State private var showingSaved = false

    private var strings: Strings { languageStore.strings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                DateHeader(date: model.date) {
                    Task { await model.goToToday() }
                }

                if let day = model.entry {
                    gospelSection(day)
                    SeasonCard(day: day)
                    footer(day)
                } else {
                    ReadingsUnavailableView(isLoading: model.isLoadingFirstTime) {
                        Task { await model.load(force: true) }
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.hidden)
        .refreshable { await model.load(force: true) }
        .simultaneousGesture(daySwipe)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showingSaved = true
                } label: {
                    Image(systemName: "bookmark")
                }
                .accessibilityLabel(strings.saved)
            }
            ToolbarItem(placement: .topBarTrailing) {
                if let link = gospelLink {
                    NavigationLink {
                        ChapterReaderView(
                            bookID: link.book.id,
                            chapter: link.reference.targetChapter,
                            focusVerse: link.reference.ranges.first?.lowerBound
                        )
                    } label: {
                        Image(systemName: "book")
                    }
                    .accessibilityLabel(strings.chapter)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel(strings.settings)
            }
        }
        .sheet(isPresented: $showingSaved) {
            SavedSheet()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in
            Task { await model.load() }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var gospelLink: (reference: ReadingReference, book: BookInfo)? {
        guard let day = model.entry,
              let slot = ReadingSlot(kind: .gospel, raw: day.gospel),
              let reference = slot.reference,
              let book = reference.book
        else { return nil }
        return (reference, book)
    }

    private var daySwipe: some Gesture {
        DragGesture(minimumDistance: 40)
            .onEnded { value in
                let horizontal = value.translation.width
                guard abs(horizontal) > 60,
                      abs(horizontal) > abs(value.translation.height) * 1.4
                else { return }
                Task { await model.step(horizontal < 0 ? 1 : -1) }
            }
    }

    @ViewBuilder
    private func gospelSection(_ day: LiturgicalDay) -> some View {
        if let slot = ReadingSlot(kind: .gospel, raw: day.gospel),
           let reference = slot.reference,
           let book = reference.book {
            VStack(alignment: .leading, spacing: 16) {
                Text(reference.display(languageStore.language))
                    .font(.system(size: 32, weight: .regular, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)

                PassageBody(reference: reference)

                NavigationLink {
                    ChapterReaderView(
                        bookID: book.id,
                        chapter: reference.targetChapter,
                        focusVerse: reference.ranges.first?.lowerBound
                    )
                } label: {
                    Label(strings.readFullChapter, systemImage: "book")
                        .font(.system(.footnote, design: .serif))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color(.secondarySystemBackground), in: Capsule())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        } else {
            Text(strings.noReadingsForDay)
                .font(.system(.body, design: .serif))
                .foregroundStyle(.secondary)
        }
    }

    private func footer(_ day: LiturgicalDay) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Divider()
            Button {
                router.showReadings()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "doc.text")
                    Text(strings.readings)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.quaternary)
                }
                .font(.system(.body, design: .serif))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack {
                Text(updatedLabel(for: day, strings: strings, locale: languageStore.locale))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
                Button {
                    Task { await model.load(force: true) }
                } label: {
                    Label(strings.refresh, systemImage: "arrow.clockwise")
                        .font(.caption2)
                }
                .foregroundStyle(.tertiary)
            }
        }
        .padding(.top, 4)
    }
}

func updatedLabel(for day: LiturgicalDay, strings: Strings, locale: Locale) -> String {
    guard day.fetchedAt != .distantPast else { return strings.offlineBadge }
    let relative = day.fetchedAt.formatted(.relative(presentation: .named).locale(locale))
    return "\(strings.updated) \(relative)"
}
