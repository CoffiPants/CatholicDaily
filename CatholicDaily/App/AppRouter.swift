import Foundation
import Observation

/// Owns which tab is showing, so any screen can send the user elsewhere.
@MainActor
@Observable
final class AppRouter {
    enum Tab: Hashable {
        case gospel, bible, readings
    }

    var tab: Tab = .gospel

    func showReadings() { tab = .readings }
    func showGospel() { tab = .gospel }
}
