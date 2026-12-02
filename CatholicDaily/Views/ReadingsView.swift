import SwiftUI
import SwiftData

/// Today's full reading list. The Gospel row sends the user to the Gospel tab,
/// which is where the app opens.
struct ReadingsView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(TodayModel.self) private var model
    @Environment(AppRouter.self) private var router

    @State private var showingSettings = false
    @State private var showingSaved = false

    private var strings: Strings { languageStore.strings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                DateHeader()

                if let day = model.entry {
                    SeasonCard(day: day)
                    readingsSection(day)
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
        .onReceive(NotificationCenter.default.publisher(for: .calendarCacheCleared)) { _ in
            model.invalidate()
            Task { await model.load(force: true) }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func readingsSection(_ day: LiturgicalDay) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(strings.readings)
                .sectionLabel()

            VStack(spacing: 0) {
                let slots = ReadingSlot.slots(for: day)
                ForEach(Array(slots.enumerated()), id: \.element.id) { index, slot in
                    if index > 0 {
                        Divider().padding(.leading, 46)
                    }
                    readingRow(slot)
                }
            }
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    @ViewBuilder
    private func readingRow(_ slot: ReadingSlot) -> some View {
        let content = HStack(alignment: .top, spacing: 12) {
            Text(slot.kind.shortTitle)
                .font(.system(.caption, design: .serif, weight: .semibold))
                .foregroundStyle(.tertiary)
                .frame(width: 22, alignment: .leading)
                .padding(.top, 3)
            VStack(alignment: .leading, spacing: 3) {
                Text(slot.kind.title(strings))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(slot.reference?.display(languageStore.language) ?? slot.raw)
                    .font(.system(.body, design: .serif))
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.quaternary)
                .padding(.top, 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .contentShape(Rectangle())

        if slot.kind == .gospel {
            Button {
                router.showGospel()
            } label: {
                content
            }
            .buttonStyle(.plain)
        } else if let reference = slot.reference, reference.book != nil {
            NavigationLink {
                ReadingDetailView(reference: reference, kind: slot.kind)
            } label: {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }

    private func footer(_ day: LiturgicalDay) -> some View {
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
}
