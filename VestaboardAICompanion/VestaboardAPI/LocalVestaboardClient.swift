import Foundation

struct LocalVestaboardClient: VestaboardClient {
    let baseURL: URL
    let apiKey: String
    let http: HTTPClient

    init(baseURL: URL, apiKey: String, http: HTTPClient = HTTPClient()) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.http = http
    }

    func send(_ document: VBMLDocument) async throws {
        let url = baseURL.appendingPathComponent("local-api/message")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "X-Vestaboard-Local-Api-Key")
        req.httpBody = try JSONEncoder().encode(document)
        try await http.sendNoBody(req)
    }
}
