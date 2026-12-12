import SwiftUI

struct DeadlineListView: View {
    @ObservedObject var viewModel: DeadlineListViewModel
    @Binding var isCreatingDeadline: Bool
    @Binding var editingDeadline: Deadline?

    var body: some View {
        VStack(spacing: 0) {
            DeadlineHeader(
                deadlineCount: viewModel.deadlines.count,
                urgentCount: viewModel.urgentDeadlineCount,
                isCreatingDeadline: $isCreatingDeadline
            )
            deadlineContent
        }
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
            List {
                ForEach(viewModel.deadlines) { deadline in
                    DeadlineRow(deadline: deadline)
                        .contentShape(Rectangle())
                        .onTapGesture { editingDeadline = deadline }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                }
                .onDelete(perform: deleteDeadlines)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .padding(.top, 10)
        }
    }

    private func deleteDeadlines(at offsets: IndexSet) {
        offsets.map { viewModel.deadlines[$0] }.forEach(viewModel.delete)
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

private struct DeadlineRow: View {
    let deadline: Deadline

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(deadline.title).font(.headline).foregroundStyle(.white)
            if !deadline.notes.isEmpty {
                Text(deadline.notes).font(.subheadline).foregroundStyle(AppTheme.secondary).lineLimit(1)
            }
            HStack {
                Label(deadline.dueDate.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                Spacer()
                Text(remainingTime).fontWeight(.semibold).foregroundStyle(AppTheme.accent)
            }
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
        .padding(.vertical, 4)
    }

    private var remainingTime: String {
        let interval = deadline.dueDate.timeIntervalSinceNow
        guard interval > 0 else { return "Overdue" }
        let hours = Int(interval / 3_600)
        return hours < 24 ? "\(hours)h" : "\(hours / 24)d"
    }
}
