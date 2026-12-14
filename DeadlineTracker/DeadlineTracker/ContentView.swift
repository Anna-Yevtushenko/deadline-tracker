import SwiftUI

@MainActor
struct ContentView: View {
    @StateObject private var viewModel: DeadlineListViewModel
    @State private var selectedTab: AppTab = .deadlines
    @State private var isCreatingDeadline = false
    @State private var selectedDeadline: Deadline?

    init(viewModel: DeadlineListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            selectedContent
        }
        .preferredColorScheme(.dark)
        .tint(AppTheme.accent)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Recount every second, so the badge changes when a deadline enters the last 24 hours.
            TimelineView(.periodic(from: .now, by: 1)) { context in
                BottomTabBar(
                    selectedTab: $selectedTab,
                    focusBadgeCount: BurningDeadline.burningCount(in: viewModel.deadlines, now: context.date)
                )
            }
        }
        .sheet(isPresented: $isCreatingDeadline) {
            DeadlineEditor(viewModel: viewModel)
        }
        .sheet(item: $selectedDeadline) { deadline in
            DeadlineDetailView(deadlineID: deadline.id, listViewModel: viewModel)
        }
    }

    @ViewBuilder
    private var selectedContent: some View {
        switch selectedTab {
        case .deadlines:
            DeadlineListView(
                viewModel: viewModel,
                isCreatingDeadline: $isCreatingDeadline,
                selectedDeadline: $selectedDeadline
            )
        case .focus:
            FocusView(listViewModel: viewModel, selectedDeadline: $selectedDeadline)
        case .calendar, .stats:
            PlaceholderScreen(tab: selectedTab)
        }
    }
}
