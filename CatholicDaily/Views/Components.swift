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
        let trimmed = raw
            .split(separator: "|", maxSplits: 1)
            .first
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } ?? ""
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

/// Weekday and date, with the reading streak at the trailing edge.
struct DateHeader: View {
    let date: Date
    var onToday: (() -> Void)?

    @Environment(LanguageStore.self) private var languageStore
    @Query private var readingDays: [ReadingDay]

    private var streak: Int {
        Streak.current(from: Set(readingDays.map(\.dayKey)), today: AppClock.today)
    }

    private var isToday: Bool {
        AppClock.isToday(date)
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(date.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(languageStore.locale)))
                .font(.system(.caption, design: .serif, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            if !isToday, let onToday {
                Button(languageStore.strings.today, action: onToday)
                    .font(.caption2.weight(.semibold))
                    .buttonStyle(.plain)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color(.secondarySystemBackground), in: Capsule())
            }
            streakBadge
        }
    }

    private var streakBadge: some View {
        HStack(spacing: 5) {
            Image(systemName: streak > 0 ? "flame.fill" : "flame")
                .font(.caption)
            Text("\(streak)")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(streak > 0 ? Color.orange : Color.secondary)
        .accessibilityLabel("\(languageStore.strings.streak): \(languageStore.strings.dayCount(streak))")
    }
}

struct SeasonCard: View {
    @Environment(LanguageStore.self) private var languageStore
    let day: LiturgicalDay

    private var strings: Strings { languageStore.strings }

    var body: some View {
        let colour = LiturgicalColour.colour(day.colourRaw)
        return HStack(alignment: .top, spacing: 0) {
            Rectangle()
                .fill(colour)
                .frame(width: 3)
                .clipShape(Capsule())
            VStack(alignment: .leading, spacing: 5) {
                Text(strings.seasonName(day.seasonRaw))
                    .sectionLabel()
                Text(strings.celebration(day.celebrationName, key: day.celebrationKey))
                    .font(.system(.body, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 14)
            .padding(.vertical, 2)
        }
        .padding(16)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Empty state shared by the Gospel and Readings tabs.
struct ReadingsUnavailableView: View {
    @Environment(LanguageStore.self) private var languageStore
    let isLoading: Bool
    let retry: () -> Void

    private var strings: Strings { languageStore.strings }

    var body: some View {
        if isLoading {
            HStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text(strings.loading).font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.vertical, 30)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text(strings.unavailableTitle)
                    .font(.system(.headline, design: .serif))
                Text(strings.unavailableBody)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button(strings.retry, action: retry)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .padding(.top, 4)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}
