import SwiftUI

enum AppTab: CaseIterable {
    case deadlines
    case focus
    case calendar
    case stats

    var title: String {
        switch self {
        case .deadlines: "Deadlines"
        case .focus: "Focus"
        case .calendar: "Calendar"
        case .stats: "Stats"
        }
    }

    var icon: String {
        switch self {
        case .deadlines: "house.fill"
        case .focus: "flame.fill"
        case .calendar: "calendar"
        case .stats: "chart.bar.fill"
        }
    }
}

struct BottomTabBar: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack {
            ForEach(AppTab.allCases, id: \.title) { tab in
                Button { selectedTab = tab } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon).font(.system(size: 18, weight: .semibold))
                        Text(tab.title).font(.caption2.weight(.medium))
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(selectedTab == tab ? AppTheme.accent : AppTheme.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(AppTheme.background.opacity(0.96))
    }
}

struct PlaceholderScreen: View {
    let tab: AppTab

    var body: some View {
        ContentUnavailableView(
            tab.title,
            systemImage: tab.icon,
            description: Text("This section is coming in the next stage.")
        )
        .foregroundStyle(AppTheme.secondary)
    }
}
