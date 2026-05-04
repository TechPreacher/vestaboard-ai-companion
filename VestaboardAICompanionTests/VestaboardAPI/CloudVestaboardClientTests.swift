import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("CloudVestaboardClient")
struct CloudVestaboardClientTests {
    @Test func sendsVBMLWithKeyHeader() async throws {
        nonisolated(unsafe) var captured: URLRequest?
        StubURLProtocol.handler = { req in
            captured = req
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data("{}".utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = CloudVestaboardClient(apiKey: "rw-test-key", http: http)
        let doc = try VBMLBuilder.build(text: "HELLO", hints: StyleHints())
        try await client.send(doc)

        let req = try #require(captured)
        #expect(req.url?.absoluteString == "https://rw.vestaboard.com/")
        #expect(req.httpMethod == "POST")
        #expect(req.value(forHTTPHeaderField: "X-Vestaboard-Read-Write-Key") == "rw-test-key")
        #expect(req.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test func surfacesNon200AsError() async throws {
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (r, Data("unauthorized".utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = CloudVestaboardClient(apiKey: "bad", http: http)
        let doc = try VBMLBuilder.build(text: "HI", hints: StyleHints())
        await #expect(throws: HTTPClient.HTTPError.self) {
            try await client.send(doc)
        }
    }
}
