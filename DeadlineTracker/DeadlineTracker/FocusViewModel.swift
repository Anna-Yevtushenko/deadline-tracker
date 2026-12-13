import Foundation
import Combine

/// View model of the Focus ("What's burning") screen — the VM in MVVM.
/// The view only shows what this class gives it and calls its methods.
///
/// `DeadlineListViewModel` stays the single source of truth: this class keeps
/// a read-only copy of its deadlines, updated through a Combine subscription,
/// and sends changes back through the list's `mutateSubtasks`.
@MainActor
final class FocusViewModel: ObservableObject {
    @Published private(set) var deadlines: [Deadline]
    private let listViewModel: DeadlineListViewModel
    private var subscriptions = Set<AnyCancellable>()

    init(listViewModel: DeadlineListViewModel) {
        self.listViewModel = listViewModel
        deadlines = listViewModel.deadlines

        // Every change in the list (add, edit, delete, subtask done) reaches this screen.
        // [weak self]: the subscription must not keep the view model alive after the
        // screen is gone — otherwise list → subscription → view model is never freed.
        listViewModel.$deadlines
            .sink { [weak self] deadlines in self?.deadlines = deadlines }
            .store(in: &subscriptions)
    }

    // Same as the other view models in the project: avoids a main-actor deinit
    // problem in the test runner.
    nonisolated deinit {}

    /// The deadline shown on top, or `nil` for the empty state.
    var burningDeadline: Deadline? {
        BurningDeadline.mostCritical(in: deadlines)
    }

    /// Up to 3 next active deadlines after the burning one.
    var upNext: [Deadline] {
        BurningDeadline.upNext(in: deadlines)
    }

    /// The recommendation for the burning deadline at the given moment.
    func advice(now: Date) -> FocusAdvice? {
        burningDeadline.map { FocusAdvice(deadline: $0, now: now) }
    }

    /// Marks the recommended subtask (first unfinished one) of the burning deadline as done.
    /// The list view model saves it, and the subscription above refreshes this screen.
    func completeNextSubtask() throws {
        guard let deadline = burningDeadline,
              let subtask = deadline.subtasks.first(where: { !$0.isCompleted }) else { return }
        try listViewModel.mutateSubtasks(for: deadline.id) { subtasks in
            if let index = subtasks.firstIndex(where: { $0.id == subtask.id }) {
                subtasks[index].isCompleted = true
            }
        }
    }
}
