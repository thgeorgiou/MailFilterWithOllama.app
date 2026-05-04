import Foundation

enum OllamaError: Error {
    case invalidURL
    case networkError(Error)
    case invalidResponse
    case decodingError
    case emptyResponse
}

struct OllamaResponse: Codable {
    let response: String
}

struct OllamaRequest: Codable {
    let model: String
    let prompt: String
    let stream: Bool
    let format: String
}

struct ClassificationResult {
    let action: EmailAction
    let reasoning: String?
    let prompt: String
    let rawResponse: String
}

struct ReasoningResponse: Codable {
    let reasoning: String?
}
