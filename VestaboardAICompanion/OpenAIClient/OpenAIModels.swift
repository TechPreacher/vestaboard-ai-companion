import Foundation

enum OpenAI {
    struct ChatMessage: Codable, Equatable, Sendable {
        let role: String
        let content: String
    }

    struct ChatRequest: Encodable {
        let model: String
        let messages: [ChatMessage]
        let temperature: Double?
    }

    struct ChatResponse: Decodable {
        struct Choice: Decodable {
            let message: ChatMessage
        }
        let choices: [Choice]
    }

    struct ModelsResponse: Decodable {
        struct Model: Decodable { let id: String }
        let data: [Model]
    }
}
