import SwiftUI

struct DeadlineListView: View {
    @ObservedObject var viewModel: DeadlineListViewModel
    @Binding var isCreatingDeadline: Bool
    @Binding var selectedDeadline: Deadline?

    var body: some View {
        VStack(spacing: 0) {
            DeadlineHeader(
                deadlineCount: viewModel.deadlines.count,
                urgentCount: viewModel.urgentDeadlineCount,
                isCreatingDeadline: $isCreatingDeadline
            )
            deadlineContent
        }
        .onAppear { viewModel.startTicking() }
        .onDisappear { viewModel.stopTicking() }
    }

    @ViewBuilder
    private var deadlineContent: some View {
        if viewModel.deadlines.isEmpty {
            ContentUnavailableView {
                Label("No deadlines yet", systemImage: "calendar.badge.plus")
            } description: {
                Text("Tap + to add your first deadline.")
            }
            .foregroundStyle(AppTheme.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                DeadlineFilterBar(viewModel: viewModel, now: viewModel.now)
                deadlineCards(visible: viewModel.visibleDeadlines(at: viewModel.now), now: viewModel.now)
            }
        }
    }

    @ViewBuilder
    private func deadlineCards(visible: [Deadline], now: Date) -> some View {
        if visible.isEmpty {
            ContentUnavailableView {
                Label("Nothing here", systemImage: "line.3.horizontal.decrease.circle")
            } description: {
                Text("No \(viewModel.statusFilter.title.lowercased()) deadlines right now.")
            }
            .foregroundStyle(AppTheme.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(visible) { deadline in
                    DeadlineCard(card: DeadlineCardViewModel(deadline: deadline, now: now))
                        .contentShape(Rectangle())
                        .onTapGesture { selectedDeadline = deadline }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                }
                .onDelete(perform: viewModel.deleteVisibleDeadlines)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .padding(.top, 6)
        }
    }
}

private struct DeadlineHeader: View {
    let deadlineCount: Int
    let urgentCount: Int
    @Binding var isCreatingDeadline: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Deadlines").font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("\(deadlineCount) upcoming · \(urgentCount) urgent")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondary)
                }
                Spacer()
                Button { isCreatingDeadline = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.black)
                        .frame(width: 48, height: 48)
                        .background(AppTheme.accent, in: Circle())
                }
                .accessibilityLabel("Create deadline")
            }
        }
        .padding(18)
        .background(AppTheme.header, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(AppTheme.secondary.opacity(0.18), lineWidth: 1)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 2)
    }
}
