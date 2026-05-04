import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("LocalVestaboardClient")
struct LocalVestaboardClientTests {
    @Test func postsToLocalEndpointWithKeyHeader() async throws {
        nonisolated(unsafe) var captured: URLRequest?
        StubURLProtocol.handler = { req in
            captured = req
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data("{}".utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let baseURL = URL(string: "http://192.168.1.50:7000")!
        let client = LocalVestaboardClient(baseURL: baseURL, apiKey: "local-key", http: http)
        let doc = try VBMLBuilder.build(text: "HI", hints: StyleHints())
        try await client.send(doc)

        let req = try #require(captured)
        #expect(req.url?.absoluteString == "http://192.168.1.50:7000/local-api/message")
        #expect(req.httpMethod == "POST")
        #expect(req.value(forHTTPHeaderField: "X-Vestaboard-Local-Api-Key") == "local-key")
    }
}
