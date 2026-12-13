import SwiftUI

@main
struct DeadlineTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: DeadlineListViewModel(store: DeadlineStore(defaults: Self.defaults)))
        }
    }

    private static let defaults: UserDefaults = {
        guard ProcessInfo.processInfo.arguments.contains("-ui-testing") else { return .standard }
        let suiteName = ProcessInfo.processInfo.environment["DEADLINE_UI_TEST_SUITE"]
            ?? "DeadlineTrackerUITests"
        let defaults = UserDefaults(suiteName: suiteName)!
        if !ProcessInfo.processInfo.arguments.contains("-ui-testing-preserve-data") {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }()
}
