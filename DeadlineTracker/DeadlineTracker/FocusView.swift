import SwiftUI

/// "What's burning" screen (Focus tab): shows only the most critical deadline
/// and what to do about it right now.
struct FocusView: View {
    @ObservedObject var viewModel: DeadlineListViewModel
    @Binding var selectedDeadline: Deadline?

    var body: some View {
        // TimelineView redraws the screen every second, so the countdown stays live
        // without touching the list's own timer.
        TimelineView(.periodic(from: .now, by: 1)) { context in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("What's burning")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)

                    if let deadline = BurningDeadline.mostCritical(in: viewModel.deadlines) {
                        focusContent(deadline, now: context.date)
                    } else {
                        emptyState
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .accessibilityIdentifier("focusScreen")
    }

    private func focusContent(_ deadline: Deadline, now: Date) -> some View {
        let advice = FocusAdvice(deadline: deadline, now: now)
        let urgency = DeadlineUrgency(dueDate: deadline.dueDate, now: now)

        return VStack(alignment: .leading, spacing: 16) {
            DeadlineCard(card: DeadlineCardViewModel(deadline: deadline, now: now))
                .accessibilityIdentifier("focusDeadlineCard")

            VStack(alignment: .leading, spacing: 8) {
                Label(advice.headline, systemImage: "flame.fill")
                    .font(.headline)
                    .foregroundStyle(urgency.color)
                    .accessibilityIdentifier("focusHeadline")
                Text(advice.message)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("focusAdvice")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))

            if let subtask = advice.nextSubtask {
                Button {
                    complete(subtask, in: deadline)
                } label: {
                    Label("Mark \u{201C}\(subtask.title)\u{201D} done", systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(AppTheme.background)
                .accessibilityIdentifier("focusCompleteSubtask")
            }

            Button("Open deadline") { selectedDeadline = deadline }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("focusOpenDeadline")
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing is burning", systemImage: "checkmark.seal")
        } description: {
            Text("No open deadlines. Add one on the Deadlines tab.")
        }
        .foregroundStyle(AppTheme.secondary)
        .padding(.top, 60)
        .accessibilityIdentifier("focusEmptyState")
    }

    /// Marks one subtask as done through the shared list view model (it also saves).
    private func complete(_ subtask: Subtask, in deadline: Deadline) {
        try? viewModel.mutateSubtasks(for: deadline.id) { subtasks in
            if let index = subtasks.firstIndex(where: { $0.id == subtask.id }) {
                subtasks[index].isCompleted = true
            }
        }
    }
}
