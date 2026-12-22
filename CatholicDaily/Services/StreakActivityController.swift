import ActivityKit
import BackgroundTasks
import Foundation
import SwiftData

/// Keeps the evening streak Live Activity in sync with the reading streak.
///
/// The reminder is only shown between 20:00 and midnight on a day that has no
/// reading yet. On iOS 26 and later a scheduled Live Activity is requested
/// ahead of time, so it starts on its own at 20:00. Earlier versions start it
/// while the app is in the foreground and fall back to a background refresh.
@MainActor
final class StreakActivityController {
    static let shared = StreakActivityController()

    static let startTaskIdentifier = "com.tomstoll.CatholicDaily.streakReminderStart"
    static let endTaskIdentifier = "com.tomstoll.CatholicDaily.streakReminderEnd"

    private var context: ModelContext?
    private var language: AppLanguage = .en
    private var foregroundTask: Task<Void, Never>?

    private init() {}

    // MARK: Background tasks

    static func registerBackgroundTasks() {
        let scheduler = BGTaskScheduler.shared
        _ = scheduler.register(forTaskWithIdentifier: startTaskIdentifier, using: nil) { task in
            guard let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor in
                await shared.runBackgroundRefresh(refresh)
            }
        }
        _ = scheduler.register(forTaskWithIdentifier: endTaskIdentifier, using: nil) { task in
            guard let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor in
                await shared.runBackgroundRefresh(refresh)
            }
        }
    }

    // MARK: Lifecycle

    func appDidBecomeActive(context: ModelContext, language: AppLanguage, now: Date = .now) {
        guard !AppClock.isPinned else { return }
        self.context = context
        self.language = language
        cancelBackgroundTasks()
        reconcile(now: now)
        scheduleForegroundTimer(now: now)
    }

    func appDidEnterBackground(context: ModelContext, language: AppLanguage, now: Date = .now) {
        guard !AppClock.isPinned else { return }
        self.context = context
        self.language = language
        cancelForegroundTimer()
        reconcile(now: now)
        scheduleBackgroundTasks(now: now)
    }

    func markReadToday(context: ModelContext, language: AppLanguage, now: Date = .now) {
        guard !AppClock.isPinned else { return }
        self.context = context
        self.language = language
        reconcile(now: now)
        scheduleForegroundTimer(now: now)
        cancelBackgroundTasks()
    }

    func languageDidChange(context: ModelContext, language: AppLanguage, now: Date = .now) {
        guard !AppClock.isPinned else { return }
        self.context = context
        self.language = language
        reconcile(now: now)
        scheduleForegroundTimer(now: now)
    }

    private func runBackgroundRefresh(_ task: BGAppRefreshTask) async {
        guard !AppClock.isPinned else {
            task.setTaskCompleted(success: true)
            return
        }
        context = AppStore.container.mainContext
        language = LanguageStore.shared.language
        cancelForegroundTimer()

        let work = Task { @MainActor in
            let now = Date()
            reconcile(now: now)
            scheduleBackgroundTasks(now: now)
        }
        task.expirationHandler = {
            work.cancel()
        }
        await work.value
        task.setTaskCompleted(success: !work.isCancelled)
    }

    // MARK: Activities

    private func reconcile(now: Date) {
        guard let context else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let todayKey = StreakSchedule.dayKey(for: today, calendar: calendar)
        let tomorrowKey = StreakSchedule.dayKey(for: tomorrow, calendar: calendar)

        let days = readingDayKeys(in: context)
        let readToday = days.contains(todayKey)
        let streak = Streak.current(from: days, today: today)
        let inWindow = StreakSchedule.isReminderWindow(now, calendar: calendar)
        let shouldShowNow = inWindow && !readToday

        enum Plan {
            case none
            case activeNow(day: Date, key: String)
            case scheduled(day: Date, key: String)
        }

        let plan: Plan
        if shouldShowNow {
            plan = .activeNow(day: today, key: todayKey)
        } else if #available(iOS 26.0, *) {
            if readToday {
                plan = .scheduled(day: tomorrow, key: tomorrowKey)
            } else {
                plan = .scheduled(day: today, key: todayKey)
            }
        } else {
            plan = .none
        }

        let desiredKey: String?
        let desiredState: StreakActivityAttributes.ContentState?
        switch plan {
        case .none:
            desiredKey = nil
            desiredState = nil
        case .activeNow(let day, let key), .scheduled(let day, let key):
            desiredKey = key
            desiredState = StreakActivityAttributes.ContentState(
                streak: streak,
                language: language.rawValue,
                reminderStart: StreakSchedule.reminderStart(for: day, calendar: calendar),
                dayEnd: StreakSchedule.dayEnd(for: day, calendar: calendar)
            )
        }

        var matching: [Activity<StreakActivityAttributes>] = []
        for activity in Activity<StreakActivityAttributes>.activities {
            if activity.attributes.dayKey == desiredKey, matching.isEmpty {
                matching.append(activity)
            } else {
                end(activity)
            }
        }

        if let activity = matching.first, let state = desiredState {
            if activity.content.state != state {
                Task {
                    await activity.update(ActivityContent(state: state, staleDate: state.dayEnd))
                }
            }
        } else if let state = desiredState {
            switch plan {
            case .none:
                break
            case .activeNow(_, let key):
                requestActive(dayKey: key, state: state)
            case .scheduled(let day, let key):
                if #available(iOS 26.0, *) {
                    let start = StreakSchedule.reminderStart(for: day, calendar: calendar)
                    requestScheduled(dayKey: key, state: state, start: start)
                }
            }
        }
    }

    private func requestActive(dayKey: String, state: StreakActivityAttributes.ContentState) {
        let attributes = StreakActivityAttributes(dayKey: dayKey)
        let content = ActivityContent(state: state, staleDate: state.dayEnd)
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            // Live Activities can be disabled or restricted by the system.
        }
    }

    @available(iOS 26.0, *)
    private func requestScheduled(dayKey: String, state: StreakActivityAttributes.ContentState, start: Date) {
        let attributes = StreakActivityAttributes(dayKey: dayKey)
        let content = ActivityContent(state: state, staleDate: state.dayEnd)
        let text = StreakActivityCopy.text(language: state.language, streak: state.streak)
        let alert = AlertConfiguration(
            title: LocalizedStringResource(stringLiteral: text.title),
            body: LocalizedStringResource(stringLiteral: text.message),
            sound: .default
        )
        do {
            _ = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil,
                style: .standard,
                alertConfiguration: alert,
                start: start
            )
        } catch {
            // Scheduled Live Activities need the app in the foreground.
        }
    }

    private func end(_ activity: Activity<StreakActivityAttributes>) {
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func readingDayKeys(in context: ModelContext) -> Set<String> {
        let descriptor = FetchDescriptor<ReadingDay>()
        let days = (try? context.fetch(descriptor)) ?? []
        return Set(days.map(\.dayKey))
    }

    // MARK: Foreground timer

    private func scheduleForegroundTimer(now: Date) {
        cancelForegroundTimer()
        guard let context else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let days = readingDayKeys(in: context)
        let readToday = days.contains(StreakSchedule.dayKey(for: today, calendar: calendar))

        let boundary: Date
        if readToday {
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
            boundary = StreakSchedule.reminderStart(for: tomorrow, calendar: calendar)
        } else if StreakSchedule.isReminderWindow(now, calendar: calendar) {
            boundary = StreakSchedule.dayEnd(for: today, calendar: calendar)
        } else {
            boundary = StreakSchedule.reminderStart(for: today, calendar: calendar)
        }

        let delay = boundary.timeIntervalSince(now)
        guard delay > 0 else { return }
        foregroundTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.foregroundTimerFired()
        }
    }

    private func foregroundTimerFired() {
        let now = Date()
        reconcile(now: now)
        scheduleForegroundTimer(now: now)
    }

    private func cancelForegroundTimer() {
        foregroundTask?.cancel()
        foregroundTask = nil
    }

    // MARK: Background scheduling

    private func scheduleBackgroundTasks(now: Date) {
        guard let context else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let todayKey = StreakSchedule.dayKey(for: today, calendar: calendar)
        let days = readingDayKeys(in: context)
        let readToday = days.contains(todayKey)

        let scheduler = BGTaskScheduler.shared
        scheduler.cancel(taskRequestWithIdentifier: Self.startTaskIdentifier)
        scheduler.cancel(taskRequestWithIdentifier: Self.endTaskIdentifier)

        let targetDay = readToday ? tomorrow : today
        let endDate = StreakSchedule.dayEnd(for: targetDay, calendar: calendar)
        if endDate > now {
            submit(identifier: Self.endTaskIdentifier, earliest: endDate)
        }

        if #available(iOS 26.0, *) {
            return
        }

        guard !readToday else { return }
        let startDate = StreakSchedule.reminderStart(for: today, calendar: calendar)
        if startDate > now {
            submit(identifier: Self.startTaskIdentifier, earliest: startDate)
        }
    }

    private func submit(identifier: String, earliest: Date) {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = earliest
        try? BGTaskScheduler.shared.submit(request)
    }

    private func cancelBackgroundTasks() {
        let scheduler = BGTaskScheduler.shared
        scheduler.cancel(taskRequestWithIdentifier: Self.startTaskIdentifier)
        scheduler.cancel(taskRequestWithIdentifier: Self.endTaskIdentifier)
    }
}
