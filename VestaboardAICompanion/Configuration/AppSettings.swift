import Foundation

struct AppSettings: Equatable, Sendable {
    var backend: APIBackend = .cloud
    var cloudReadWriteKey: String?
    var localBaseURL: URL?
    var localAPIKey: String?
    var openAIAPIKey: String?
    var openAIModel: String = "gpt-4o-mini"
    var defaultPrompt: String = "Write a short uplifting message for a Vestaboard Note (max 45 characters)."
}
