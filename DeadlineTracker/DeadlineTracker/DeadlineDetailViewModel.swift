import Foundation
import Combine

enum DeadlineDetailError: LocalizedError, Equatable {
    case deadlineNotFound
    case subtaskNotFound

    var errorDescription: String? {
        switch self {
        case .deadlineNotFound: "This deadline no longer exists."
        case .subtaskNotFound: "This subtask no longer exists."
        }
    }
}

@MainActor
final class DeadlineDetailViewModel: ObservableObject {
    let deadlineID: UUID
    @Published private(set) var deadline: Deadline?
    @Published private(set) var now: Date
    private let listViewModel: DeadlineListViewModel
    private var subscriptions = Set<AnyCancellable>()

    init(deadlineID: UUID, listViewModel: DeadlineListViewModel) {
        self.deadlineID = deadlineID
        self.listViewModel = listViewModel
        deadline = listViewModel.deadlines.first { $0.id == deadlineID }
        now = listViewModel.now

        listViewModel.$deadlines
            .map { deadlines in deadlines.first { $0.id == deadlineID } }
            .removeDuplicates()
            .sink { [weak self] deadline in self?.deadline = deadline }
            .store(in: &subscriptions)

        listViewModel.$now
            .removeDuplicates()
            .sink { [weak self] now in self?.now = now }
            .store(in: &subscriptions)
    }

    nonisolated deinit {}

    var subtasks: [Subtask] { deadline?.subtasks ?? [] }

    var workload: DeadlineWorkload? {
        deadline.map { DeadlineWorkload(deadline: $0, now: now) }
    }

    func addSubtask(title: String, estimatedHours: Double) throws {
        try SubtaskValidator.validate(title: title, estimatedHours: estimatedHours)
        let subtask = Subtask(title: title, estimatedHours: estimatedHours)
        try listViewModel.mutateSubtasks(for: deadlineID) { $0.append(subtask) }
    }

    func updateSubtask(id: UUID, title: String, estimatedHours: Double) throws {
        try SubtaskValidator.validate(title: title, estimatedHours: estimatedHours)
        try listViewModel.mutateSubtasks(for: deadlineID) { subtasks in
            guard let index = subtasks.firstIndex(where: { $0.id == id }) else {
                throw DeadlineDetailError.subtaskNotFound
            }
            let current = subtasks[index]
            subtasks[index] = Subtask(id: current.id, title: title, estimatedHours: estimatedHours,
                                      isCompleted: current.isCompleted)
        }
    }

    func toggleSubtask(id: UUID) throws {
        try listViewModel.mutateSubtasks(for: deadlineID) { subtasks in
            guard let index = subtasks.firstIndex(where: { $0.id == id }) else {
                throw DeadlineDetailError.subtaskNotFound
            }
            subtasks[index].isCompleted.toggle()
        }
    }

    func deleteSubtask(id: UUID) throws {
        try listViewModel.mutateSubtasks(for: deadlineID) { subtasks in
            guard let index = subtasks.firstIndex(where: { $0.id == id }) else {
                throw DeadlineDetailError.subtaskNotFound
            }
            subtasks.remove(at: index)
        }
    }
}
