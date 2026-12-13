import SwiftUI

@MainActor
struct DeadlineDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @StateObject private var viewModel: DeadlineDetailViewModel
    private let listViewModel: DeadlineListViewModel
    @State private var editingDeadline: Deadline?
    @State private var actionError: String?
    @State private var subtaskEditor: SubtaskEditorRoute?

    init(deadlineID: UUID, listViewModel: DeadlineListViewModel) {
        self.listViewModel = listViewModel
        _viewModel = StateObject(wrappedValue: DeadlineDetailViewModel(
            deadlineID: deadlineID, listViewModel: listViewModel
        ))
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    actionRow
                    if let deadline = viewModel.deadline, let workload = viewModel.workload {
                        deadlineHeader(deadline)
                        progressSection(workload)
                        workloadSection(workload)
                        subtasksSection(workload)
                    } else {
                        ContentUnavailableView {
                            Label("Deadline unavailable", systemImage: "calendar.badge.exclamationmark")
                        } description: {
                            Text("This deadline no longer exists.")
                        }
                        .foregroundStyle(AppTheme.secondary)
                    }
                    if let actionError {
                        Label(actionError, systemImage: "exclamationmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.overdue)
                            .padding(14)
                            .background(AppTheme.overdue.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
        }
        .preferredColorScheme(.dark)
        .tint(AppTheme.accent)
        .sheet(item: $editingDeadline, onDismiss: {
            if viewModel.deadline == nil { dismiss() }
        }) { deadline in
            DeadlineEditor(viewModel: listViewModel, deadline: deadline)
        }
        .sheet(item: $subtaskEditor) { route in
            SubtaskEditor(viewModel: viewModel, subtask: route.subtask)
        }
    }

    private var actionRow: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Label("Deadlines", systemImage: "chevron.left")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.secondary)
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("deadlineDetailBack")
            Spacer()
            if let deadline = viewModel.deadline {
                Button("Edit") { editingDeadline = deadline }
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("deadlineDetailEdit")
            }
        }
    }

    private func deadlineHeader(_ deadline: Deadline) -> some View {
        let card = DeadlineCardViewModel(deadline: deadline, now: viewModel.now)
        return VStack(alignment: .leading, spacing: 12) {
            Text(deadline.title)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("deadlineDetailTitle")
            if !deadline.notes.isEmpty {
                Text(deadline.notes)
                    .foregroundStyle(AppTheme.secondary)
            }
            VStack(alignment: .leading, spacing: 10) {
                Label(card.urgency.title, systemImage: card.urgency.icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(card.urgency.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(card.urgency.color.opacity(0.14), in: Capsule())
                Text(card.countdown.caption.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.secondary)
                Text(card.countdown.text)
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(card.urgency.color)
                    .accessibilityIdentifier("deadlineDetailCountdown")
                Label(card.dueDateText, systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func progressSection(_ workload: DeadlineWorkload) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                sectionTitle("OVERALL PROGRESS", icon: "chart.bar.fill")
                Spacer(minLength: 8)
                Text(workload.progress, format: .percent.precision(.fractionLength(0)))
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.accent)
                    .accessibilityIdentifier("deadlineProgressPercentage")
            }
            AnimatedProgressBar(progress: workload.progress)
                .frame(height: 8)
                .accessibilityHidden(true)
            Text("\(workload.completedCount) of \(workload.totalCount) subtasks completed")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondary)
                .accessibilityIdentifier("deadlineProgressCount")
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private func workloadSection(_ workload: DeadlineWorkload) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("WORKLOAD", icon: "clock")
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 12) { workloadCards(workload) }
            } else {
                HStack(alignment: .top, spacing: 12) { workloadCards(workload) }
            }
        }
    }

    @ViewBuilder
    private func workloadCards(_ workload: DeadlineWorkload) -> some View {
        metricCard(title: "Remaining work", value: hoursText(workload.remainingHours),
                   icon: "clock", color: .white, identifier: "deadlineRemainingHours")
        metricCard(title: "Required per day", value: workload.hoursPerDay.map { hoursText($0) } ?? "Overdue",
                   icon: "calendar.badge.clock", color: workload.hoursPerDay == nil ? AppTheme.overdue : AppTheme.accent,
                   identifier: "deadlineHoursPerDay")
    }

    private func metricCard(title: String, value: String, icon: String, color: Color,
                            identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.secondary)
                .accessibilityHidden(true)
            Text(value)
                .font(.system(.title2, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .accessibilityIdentifier(identifier)
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private func subtasksSection(_ workload: DeadlineWorkload) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionTitle("SUBTASKS", icon: "checklist")
                Spacer()
                Text("\(workload.completedCount)/\(workload.totalCount)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
            }
            if viewModel.subtasks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "checklist")
                        .font(.title2)
                        .accessibilityHidden(true)
                    Text("No subtasks yet")
                        .font(.headline)
                        .accessibilityIdentifier("deadlineEmptySubtasks")
                    Text("Break this deadline into smaller steps.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(AppTheme.secondary)
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.subtasks) { subtask in
                        subtaskRow(subtask)
                        if subtask.id != viewModel.subtasks.last?.id {
                            Divider().overlay(AppTheme.secondary.opacity(0.22))
                        }
                    }
                }
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
            }
            Button {
                subtaskEditor = .create
            } label: {
                Label("Add subtask", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(AppTheme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("deadlineAddSubtask")
        }
    }

    private func subtaskRow(_ subtask: Subtask) -> some View {
        HStack(spacing: 4) {
            Button {
                do {
                    try viewModel.toggleSubtask(id: subtask.id)
                    actionError = nil
                } catch {
                    actionError = error.localizedDescription
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: subtask.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(subtask.isCompleted ? AppTheme.accent : AppTheme.secondary)
                    Text(subtask.title)
                        .strikethrough(subtask.isCompleted)
                        .foregroundStyle(subtask.isCompleted ? AppTheme.secondary : .white)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    Text(hoursText(subtask.estimatedHours))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondary)
                }
                .padding(.vertical, 14)
                .padding(.leading, 14)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(subtask.title)
            .accessibilityValue("\(subtask.isCompleted ? "Completed" : "Not completed"), \(hoursText(subtask.estimatedHours))")
            .accessibilityHint("Toggles completion")
            .accessibilityIdentifier("subtaskToggle-\(subtask.id.uuidString)")
            Button {
                subtaskEditor = .edit(subtask)
            } label: {
                Image(systemName: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit \(subtask.title)")
            .accessibilityIdentifier("subtaskEdit-\(subtask.id.uuidString)")
            .padding(.trailing, 4)
        }
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func hoursText(_ hours: Double) -> String {
        if hours > 0 && hours < 0.01 { return "<0.01 h" }
        return "\(hours.formatted(.number.precision(.fractionLength(0...2)))) h"
    }
}

private enum SubtaskEditorRoute: Identifiable {
    case create
    case edit(Subtask)

    var id: String {
        switch self {
        case .create: "create"
        case .edit(let subtask): subtask.id.uuidString
        }
    }

    var subtask: Subtask? {
        switch self {
        case .create: nil
        case .edit(let subtask): subtask
        }
    }
}
