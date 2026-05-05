import Foundation

struct OpenAIClient: Sendable {
    static let baseURL = URL(string: "https://api.openai.com/v1")!

    let apiKey: String
    let http: HTTPClient

    init(apiKey: String, http: HTTPClient = HTTPClient()) {
        self.apiKey = apiKey
        self.http = http
    }

    func listModels() async throws -> [String] {
        var req = URLRequest(url: Self.baseURL.appendingPathComponent("models"))
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let resp: OpenAI.ModelsResponse = try await http.send(req)
        return resp.data.map(\.id)
    }

    func chat(model: String, messages: [OpenAI.ChatMessage], temperature: Double? = 0.7) async throws -> String {
        var req = URLRequest(url: Self.baseURL.appendingPathComponent("chat/completions"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let body = OpenAI.ChatRequest(model: model, messages: messages, temperature: temperature)
        req.httpBody = try JSONEncoder().encode(body)
        let resp: OpenAI.ChatResponse = try await http.send(req)
        return resp.choices.first?.message.content ?? ""
    }
}
