import Foundation

enum SubtaskValidationError: LocalizedError, Equatable {
    case emptyTitle
    case titleTooLong
    case invalidHours

    var errorDescription: String? {
        switch self {
        case .emptyTitle: "Enter a subtask title."
        case .titleTooLong: "The title must be 80 characters or fewer."
        case .invalidHours: "Enter a number of hours greater than 0 and no more than 1,000."
        }
    }
}

enum SubtaskValidator {
    static func validate(title: String, estimatedHours: Double) throws {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { throw SubtaskValidationError.emptyTitle }
        guard trimmedTitle.count <= 80 else { throw SubtaskValidationError.titleTooLong }
        guard estimatedHours.isFinite, estimatedHours > 0, estimatedHours <= 1_000 else {
            throw SubtaskValidationError.invalidHours
        }
    }
}
