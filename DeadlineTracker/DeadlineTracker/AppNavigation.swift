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
    /// Red number on the Focus tab: how many deadlines are burning (0 = no badge).
    var focusBadgeCount = 0

    var body: some View {
        HStack {
            ForEach(AppTab.allCases, id: \.title) { tab in
                Button { selectedTab = tab } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon).font(.system(size: 18, weight: .semibold))
                            .overlay(alignment: .topTrailing) {
                                if tab == .focus && focusBadgeCount > 0 {
                                    TabBadge(count: focusBadgeCount)
                                }
                            }
                        Text(tab.title).font(.caption2.weight(.medium))
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(selectedTab == tab ? AppTheme.accent : AppTheme.secondary)
                }
                // The tab keeps its name ("Focus"); VoiceOver and UI tests read the count as the value.
                .accessibilityValue(tab == .focus && focusBadgeCount > 0 ? "\(focusBadgeCount) burning" : "")
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(AppTheme.background.opacity(0.96))
    }
}

/// Small red circle with a number, like the badge on an app icon.
private struct TabBadge: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 5)
            .frame(minWidth: 16, minHeight: 16)
            .background(AppTheme.overdue, in: Capsule())
            .offset(x: 10, y: -6)
            .accessibilityHidden(true)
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
