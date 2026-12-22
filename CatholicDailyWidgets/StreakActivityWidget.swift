import ActivityKit
import SwiftUI
import WidgetKit

@main
struct CatholicDailyWidgets: WidgetBundle {
    var body: some Widget {
        StreakActivityWidget()
    }
}

struct StreakActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StreakActivityAttributes.self) { context in
            StreakLockScreenView(state: context.state)
                .activityBackgroundTint(Color(red: 0.12, green: 0.10, blue: 0.08))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 5) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        if context.state.streak > 0 {
                            Text("\(context.state.streak)")
                                .font(.system(.title3, design: .rounded, weight: .bold))
                                .monospacedDigit()
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.reminderStart...context.state.dayEnd, countsDown: true)
                        .font(.system(.footnote, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 76, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    let text = StreakActivityCopy.text(language: context.state.language, streak: context.state.streak)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(text.title)
                            .font(.system(.footnote, design: .serif, weight: .semibold))
                        Text(text.message)
                            .font(.system(.caption2, design: .serif))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
            } compactTrailing: {
                if context.state.streak > 0 {
                    Text("\(context.state.streak)")
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .monospacedDigit()
                }
            } minimal: {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
            }
            .keylineTint(.orange)
        }
    }
}

private struct StreakLockScreenView: View {
    let state: StreakActivityAttributes.ContentState

    var body: some View {
        let text = StreakActivityCopy.text(language: state.language, streak: state.streak)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 11) {
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 1) {
                    Text(text.title)
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(.white)
                    if !text.dayCount.isEmpty {
                        Text(text.dayCount)
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .foregroundStyle(.orange)
                            .monospacedDigit()
                    }
                }
                Spacer(minLength: 10)
                Text(timerInterval: state.reminderStart...state.dayEnd, countsDown: true)
                    .font(.system(.callout, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 88, alignment: .trailing)
            }
            Text(text.message)
                .font(.system(.footnote, design: .serif))
                .foregroundStyle(.white.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }
}
