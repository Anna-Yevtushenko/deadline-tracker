import SwiftUI

struct DeadlineFilterBar: View {
    @ObservedObject var viewModel: DeadlineListViewModel
    let now: Date

    var body: some View {
        HStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(DeadlineStatusFilter.allCases) { filter in
                        FilterChip(
                            title: filter.title,
                            count: viewModel.count(for: filter, at: now),
                            isSelected: viewModel.statusFilter == filter
                        ) { viewModel.statusFilter = filter }
                        .accessibilityIdentifier("filter-\(filter.rawValue)")
                    }
                }
            }
            sortMenu
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort", selection: $viewModel.sortOrder) {
                ForEach(DeadlineSortOrder.allCases) { order in
                    Text(order.title).tag(order)
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 36, height: 36)
                .background(AppTheme.surface, in: Circle())
        }
        .accessibilityLabel("Sort deadlines")
        .accessibilityIdentifier("sortMenu")
    }
}

private struct FilterChip: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title)
                Text("\(count)")
                    .monospacedDigit()
                    .opacity(0.7)
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(isSelected ? .black : AppTheme.secondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .background(isSelected ? AppTheme.accent : AppTheme.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
