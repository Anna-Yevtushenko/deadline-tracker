import Foundation

struct Subtask: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var estimatedHours: Double
    var isCompleted: Bool

    init(id: UUID = UUID(), title: String, estimatedHours: Double, isCompleted: Bool = false) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.estimatedHours = estimatedHours
        self.isCompleted = isCompleted
    }
}
