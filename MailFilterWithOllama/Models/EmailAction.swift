import Foundation

enum EmailAction: Codable, Equatable {
    case spam
    case trash
    case read
    case flag
    case none

    enum CodingKeys: String, CodingKey {
        case action
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let action = try container.decode(String.self, forKey: .action)

        switch action {
        case "spam":
            self = .spam
        case "trash":
            self = .trash
        case "mark_as_read":
            self = .read
        case "flag":
            self = .flag
        case "none":
            self = .none
        default:
            self = .none
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .spam:
            try container.encode("spam", forKey: .action)
        case .trash:
            try container.encode("trash", forKey: .action)
        case .read:
            try container.encode("mark_as_read", forKey: .action)
        case .flag:
            try container.encode("flag", forKey: .action)
        case .none:
            try container.encode("none", forKey: .action)
        }
    }
}

// MARK: - Display Helpers

extension EmailAction {
    var displayText: String {
        switch self {
        case .spam:
            return "Marked as spam"
        case .trash:
            return "Trashed email"
        case .read:
            return "Marked as read"
        case .flag:
            return "Flagged mail"
        case .none:
            return "No action taken"
        }
    }

    var logDescription: String {
        switch self {
        case .spam:
            return "Moved to Spam"
        case .trash:
            return "Trashed email"
        case .read:
            return "Marked as read"
        case .flag:
            return "Flagged mail"
        case .none:
            return "No action taken"
        }
    }
}
