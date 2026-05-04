import Foundation

struct CloudVestaboardClient: VestaboardClient {
    static let endpoint = URL(string: "https://rw.vestaboard.com/")!

    let apiKey: String
    let http: HTTPClient

    init(apiKey: String, http: HTTPClient = HTTPClient()) {
        self.apiKey = apiKey
        self.http = http
    }

    func send(_ document: VBMLDocument) async throws {
        var req = URLRequest(url: Self.endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "X-Vestaboard-Read-Write-Key")
        req.httpBody = try JSONEncoder().encode(document)
        try await http.sendNoBody(req)
    }
}
