import Foundation
import Combine

@MainActor
final class DeadlineListViewModel: ObservableObject {
    @Published private(set) var deadlines: [Deadline]
    private let store: DeadlineStore

    init(store: DeadlineStore) {
        self.store = store
        deadlines = store.load()
    }

    var urgentDeadlineCount: Int {
        deadlines.filter(isUrgent).count
    }

    func create(title: String, notes: String, dueDate: Date) throws {
        try DeadlineValidator.validate(title: title, dueDate: dueDate)
        deadlines.append(Deadline(title: title, notes: notes, dueDate: dueDate))
        persist()
    }

    func update(_ deadline: Deadline, title: String, notes: String, dueDate: Date) throws {
        try DeadlineValidator.validate(title: title, dueDate: dueDate)
        guard let index = deadlines.firstIndex(where: { $0.id == deadline.id }) else { return }
        deadlines[index] = Deadline(id: deadline.id, title: title, notes: notes, dueDate: dueDate, createdAt: deadline.createdAt)
        persist()
    }

    func delete(_ deadline: Deadline) {
        deadlines.removeAll { $0.id == deadline.id }
        persist()
    }

    private func isUrgent(_ deadline: Deadline) -> Bool {
        let interval = deadline.dueDate.timeIntervalSinceNow
        return interval > 0 && interval <= 86_400
    }

    private func persist() {
        deadlines.sort { $0.dueDate < $1.dueDate }
        store.save(deadlines)
    }
}
