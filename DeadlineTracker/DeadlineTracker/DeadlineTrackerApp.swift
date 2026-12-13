import SwiftUI

@main
struct DeadlineTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: DeadlineListViewModel(store: DeadlineStore(defaults: Self.defaults)))
        }
    }

    private static var defaults: UserDefaults {
        guard ProcessInfo.processInfo.arguments.contains("-ui-testing") else { return .standard }
        let suiteName = "DeadlineTrackerUITests"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }
}
