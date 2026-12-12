import SwiftUI

@main
struct DeadlineTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: DeadlineListViewModel(store: DeadlineStore()))
        }
    }
}
