import SwiftUI
import SwiftData

enum ReadingKind: String, CaseIterable, Identifiable {
    case first, psalm, second, acclamation, gospel

    var id: String { rawValue }

    func title(_ strings: Strings) -> String {
        switch self {
        case .first: strings.firstReading
        case .psalm: strings.psalm
        case .second: strings.secondReading
        case .acclamation: strings.acclamation
        case .gospel: strings.gospel
        }
    }

    var shortTitle: String {
        switch self {
        case .first: "I"
        case .psalm: "Ps"
        case .second: "II"
        case .acclamation: "A"
        case .gospel: "Ev"
        }
    }
}

struct ReadingSlot: Identifiable {
    let kind: ReadingKind
    let reference: ReadingReference?
    let raw: String
    var id: ReadingKind { kind }

    init?(kind: ReadingKind, raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        self.kind = kind
        self.raw = trimmed
        self.reference = ReadingReference.parse(trimmed)
    }

    static func slots(for day: LiturgicalDay) -> [ReadingSlot] {
        [
            ReadingSlot(kind: .first, raw: day.firstReading),
            ReadingSlot(kind: .psalm, raw: day.responsorialPsalm),
            ReadingSlot(kind: .second, raw: day.secondReading),
            ReadingSlot(kind: .acclamation, raw: day.gospelAcclamation),
            ReadingSlot(kind: .gospel, raw: day.gospel),
        ].compactMap { $0 }
    }
}

enum LiturgicalColour {
    static func colour(_ raw: String) -> Color {
        switch raw.lowercased() {
        case "purple", "violet": Color(red: 0.40, green: 0.29, blue: 0.54)
        case "white": Color(red: 0.93, green: 0.91, blue: 0.86)
        case "red": Color(red: 0.72, green: 0.20, blue: 0.17)
        case "green": Color(red: 0.24, green: 0.42, blue: 0.30)
        case "rose": Color(red: 0.82, green: 0.49, blue: 0.55)
        default: .secondary
        }
    }
}

struct TodayView: View {
    @Environment(LanguageStore.self) private var languageStore
    @Environment(ScriptureLibrary.self) private var library
    @Environment(\.modelContext) private var context
    @Query private var readingDays: [ReadingDay]

    @State private var model = TodayModel()
    @State private var showingSettings = false

    private var strings: Strings { languageStore.strings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                if let entry = model.entry {
                    seasonCard(entry)
                    streakRow
                    readingsSection(entry)
                    footer(entry)
                } else if model.isLoadingFirstTime {
                    loadingState
                } else {
                    unavailableState
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemBackground))
        .refreshable { await model.load(force: true) }
        .task {
            model.attach(context)
            await model.load()
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in
            Task { await library.loadAndWait(languageStore.language) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .calendarCacheCleared)) { _ in
            model.invalidate()
            Task { await model.load(force: true) }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.body)
                }
                .accessibilityLabel(strings.settings)
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).locale(languageStore.locale)))
                    .sectionLabel()
                Spacer()
                streakBadge
            }
            Text(Date.now.formatted(.dateTime.day().month(.wide).locale(languageStore.locale)))
                .font(.system(size: 38, weight: .regular, design: .serif))
                .foregroundStyle(.primary)
                .padding(.top, 2)
        }
    }

    private var streakBadge: some View {
        let streak = Streak.current(from: Set(readingDays.map(\.dayKey)))
        return HStack(spacing: 5) {
            Image(systemName: streak > 0 ? "flame.fill" : "flame")
                .font(.caption)
            Text("\(streak)")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(streak > 0 ? Color.orange : Color.secondary)
        .accessibilityLabel("\(strings.streak): \(strings.dayCount(streak))")
    }

    // MARK: Season

    private func seasonCard(_ day: LiturgicalDay) -> some View {
        let colour = LiturgicalColour.colour(day.colourRaw)
        return HStack(alignment: .top, spacing: 0) {
            Rectangle()
                .fill(colour)
                .frame(width: 3)
                .clipShape(Capsule())
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(strings.seasonName(day.seasonRaw))
                        .sectionLabel()
                    if !day.grade.isEmpty {
                        Text(strings.gradeName(day.grade))
                            .sectionLabel()
                            .foregroundStyle(.tertiary)
                    }
                }
                Text(strings.celebration(day.celebrationName, key: day.celebrationKey))
                    .font(.system(.title3, design: .serif))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Circle()
                        .fill(colour)
                        .frame(width: 7, height: 7)
                        .overlay(Circle().strokeBorder(.separator, lineWidth: colour == .white ? 1 : 0))
                    Text(strings.colourName(day.colourRaw))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.leading, 14)
            .padding(.vertical, 2)
        }
        .padding(18)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var streakRow: some View {
        let streak = Streak.current(from: Set(readingDays.map(\.dayKey)))
        return HStack {
            Label("\(strings.streak): \(strings.dayCount(streak))",
                  systemImage: "flame")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer()
            if readingDays.contains(where: { $0.dayKey == Date.now.dayKey }) {
                Label(strings.readTodayDone, systemImage: "checkmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Readings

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
                    .foregroundStyle(.primary)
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

        if let reference = slot.reference, reference.book != nil {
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

    // MARK: States

    private func updatedLabel(_ day: LiturgicalDay) -> String {
        guard day.fetchedAt != .distantPast else { return strings.offlineBadge }
        let relative = day.fetchedAt.formatted(
            .relative(presentation: .named).locale(languageStore.locale)
        )
        return "\(strings.updated) \(relative)"
    }

    private var loadingState: some View {
        HStack(spacing: 10) {
            ProgressView().controlSize(.small)
            Text(strings.loading).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 30)
    }

    private var unavailableState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(strings.unavailableTitle)
                .font(.system(.headline, design: .serif))
            Text(strings.unavailableBody)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button(strings.retry) {
                Task { await model.load(force: true) }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func footer(_ day: LiturgicalDay) -> some View {
        HStack {
            Text(updatedLabel(day))
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Spacer()
            Button {
                Task { await model.load(force: true) }
            } label: {
                Label(strings.refresh, systemImage: "arrow.clockwise")
                    .labelStyle(.titleAndIcon)
                    .font(.caption2)
            }
            .foregroundStyle(.tertiary)
        }
    }
}
