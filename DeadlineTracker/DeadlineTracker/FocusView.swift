import SwiftUI

/// "What's burning" screen (Focus tab): shows only the most critical deadline
/// and what to do about it right now. All logic lives in `FocusViewModel`.
struct FocusView: View {
    // @StateObject: SwiftUI creates the view model once and keeps it while the screen exists.
    @StateObject private var viewModel: FocusViewModel
    @Binding var selectedDeadline: Deadline?

    init(listViewModel: DeadlineListViewModel, selectedDeadline: Binding<Deadline?>) {
        _viewModel = StateObject(wrappedValue: FocusViewModel(listViewModel: listViewModel))
        _selectedDeadline = selectedDeadline
    }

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

                    if let deadline = viewModel.burningDeadline,
                       let advice = viewModel.advice(now: context.date) {
                        focusContent(deadline, advice: advice, now: context.date)
                        upNextSection(now: context.date)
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

    private func focusContent(_ deadline: Deadline, advice: FocusAdvice, now: Date) -> some View {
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
                    try? viewModel.completeNextSubtask()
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

    /// "Up next": the next few active deadlines after the burning one.
    /// Hidden when there are none.
    @ViewBuilder
    private func upNextSection(now: Date) -> some View {
        let next = viewModel.upNext
        if !next.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("UP NEXT")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.secondary)
                ForEach(next) { deadline in
                    upNextRow(deadline, now: now)
                }
            }
        }
    }

    /// One compact row: title on the left, time left on the right in the urgency color.
    /// Tapping it opens the deadline.
    private func upNextRow(_ deadline: Deadline, now: Date) -> some View {
        let card = DeadlineCardViewModel(deadline: deadline, now: now)
        return Button {
            selectedDeadline = deadline
        } label: {
            HStack {
                Text(card.title)
                    .foregroundStyle(.white)
                Spacer()
                Text(card.countdown.text)
                    .monospacedDigit()
                    .foregroundStyle(card.urgency.color)
            }
            .padding(14)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityLabel("\(card.title), \(card.urgency.title)")
        .accessibilityIdentifier("focusUpNextRow")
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
}
