import Foundation
import HealthKit
import Observation
#if canImport(UIKit)
import UIKit
#endif

/// Logs each stretch of time the app is open as a mindful session in Apple Health.
@MainActor
@Observable
final class MeditationLogger {
    private let store = HKHealthStore()
    private var sessionStart: Date?
    private var authorizationTask: Task<Bool, Never>?

    private var mindfulType: HKCategoryType? {
        HKObjectType.categoryType(forIdentifier: .mindfulSession)
    }

    /// Call when the app becomes active. Starts a session if one is not already running.
    func appDidBecomeActive() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        if sessionStart == nil {
            sessionStart = Date()
        }
        requestAuthorizationIfNeeded()
    }

    /// Call when the app leaves the foreground. Saves the session to Apple Health.
    func appDidResignActive() {
        guard let start = sessionStart else { return }
        sessionStart = nil
        let end = Date()
        guard end > start, let type = mindfulType else { return }

        #if canImport(UIKit)
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Save meditation")
        #endif

        Task {
            defer {
                #if canImport(UIKit)
                if backgroundTask != .invalid {
                    UIApplication.shared.endBackgroundTask(backgroundTask)
                }
                #endif
            }
            let authorized = await ensureAuthorization()
            guard authorized else { return }
            let sample = HKCategorySample(
                type: type,
                value: HKCategoryValue.notApplicable.rawValue,
                start: start,
                end: end
            )
            try? await store.save(sample)
        }
    }

    private func requestAuthorizationIfNeeded() {
        Task { _ = await ensureAuthorization() }
    }

    private func ensureAuthorization() async -> Bool {
        if let task = authorizationTask {
            return await task.value
        }
        guard HKHealthStore.isHealthDataAvailable(), let type = mindfulType else { return false }
        let store = store
        let task = Task { () -> Bool in
            do {
                try await store.requestAuthorization(toShare: [type], read: [])
            } catch {
                return false
            }
            return store.authorizationStatus(for: type) == .sharingAuthorized
        }
        authorizationTask = task
        return await task.value
    }
}
