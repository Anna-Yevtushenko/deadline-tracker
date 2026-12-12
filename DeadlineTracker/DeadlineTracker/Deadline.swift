import Foundation

struct Deadline: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var notes: String
    var dueDate: Date
    var createdAt: Date

    init(id: UUID = UUID(), title: String, notes: String = "", dueDate: Date, createdAt: Date = .now) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        self.dueDate = dueDate
        self.createdAt = createdAt
    }
}

enum DeadlineValidationError: LocalizedError, Equatable {
    case emptyTitle
    case titleTooLong
    case dateInPast

    var errorDescription: String? {
        switch self {
        case .emptyTitle: "Enter a deadline title."
        case .titleTooLong: "The title must be 80 characters or fewer."
        case .dateInPast: "Choose a future date and time."
        }
    }
}

enum DeadlineValidator {
    static func validate(title: String, dueDate: Date, now: Date = .now) throws {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { throw DeadlineValidationError.emptyTitle }
        guard trimmedTitle.count <= 80 else { throw DeadlineValidationError.titleTooLong }
        guard dueDate > now else { throw DeadlineValidationError.dateInPast }
    }
}
