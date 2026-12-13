import Foundation

struct Deadline: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var notes: String
    var dueDate: Date
    var createdAt: Date
    var subtasks: [Subtask]

    init(id: UUID = UUID(), title: String, notes: String = "", dueDate: Date, createdAt: Date = .now, subtasks: [Subtask] = []) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        self.dueDate = dueDate
        self.createdAt = createdAt
        self.subtasks = subtasks
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, notes, dueDate, createdAt, subtasks
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        notes = try container.decode(String.self, forKey: .notes)
        dueDate = try container.decode(Date.self, forKey: .dueDate)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        subtasks = try container.decodeIfPresent([Subtask].self, forKey: .subtasks) ?? []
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
