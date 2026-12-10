import Foundation

enum PlannerError: LocalizedError, Equatable {
    case emptyTitle
    case titleTooLong
    case noteTooLong
    case invalidReferenceURL
    case invalidPriority
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .emptyTitle: return "Title is required."
        case .titleTooLong: return "Title must be \(PlanLimits.title) characters or fewer."
        case .noteTooLong: return "Notes must be \(PlanLimits.note) characters or fewer."
        case .invalidReferenceURL: return "Reference link must be an http(s) URL."
        case .invalidPriority: return "Priority must be between 1 and 5."
        case .saveFailed(let message): return "Could not save: \(message)"
        }
    }
}
