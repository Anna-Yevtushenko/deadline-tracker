import SwiftUI

@MainActor
struct ContentView: View {
    @StateObject private var viewModel: DeadlineListViewModel
    @State private var selectedTab: AppTab = .deadlines
    @State private var isCreatingDeadline = false
    @State private var editingDeadline: Deadline?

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
            BottomTabBar(selectedTab: $selectedTab)
        }
        .sheet(isPresented: $isCreatingDeadline) {
            DeadlineEditor(viewModel: viewModel)
        }
        .sheet(item: $editingDeadline) { deadline in
            DeadlineEditor(viewModel: viewModel, deadline: deadline)
        }
    }

    @ViewBuilder
    private var selectedContent: some View {
        switch selectedTab {
        case .deadlines:
            DeadlineListView(
                viewModel: viewModel,
                isCreatingDeadline: $isCreatingDeadline,
                editingDeadline: $editingDeadline
            )
        case .focus, .calendar, .stats:
            PlaceholderScreen(tab: selectedTab)
        }
    }
}
