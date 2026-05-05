import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("OpenAIClient")
struct OpenAIClientTests {
    @Test func listModelsReturnsIDs() async throws {
        StubURLProtocol.handler = { req in
            #expect(req.url?.absoluteString == "https://api.openai.com/v1/models")
            #expect(req.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test")
            let body = #"{"data":[{"id":"gpt-4o","object":"model"},{"id":"gpt-4o-mini","object":"model"}]}"#
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data(body.utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = OpenAIClient(apiKey: "sk-test", http: http)
        let ids = try await client.listModels()
        #expect(ids == ["gpt-4o", "gpt-4o-mini"])
    }

    @Test func chatCompletionReturnsContent() async throws {
        StubURLProtocol.handler = { req in
            #expect(req.url?.absoluteString == "https://api.openai.com/v1/chat/completions")
            #expect(req.httpMethod == "POST")
            let body = #"{"choices":[{"message":{"role":"assistant","content":"HELLO"}}]}"#
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, Data(body.utf8))
        }
        let http = HTTPClient(session: makeStubSession())
        let client = OpenAIClient(apiKey: "sk-test", http: http)
        let result = try await client.chat(
            model: "gpt-4o-mini",
            messages: [.init(role: "user", content: "say hi")]
        )
        #expect(result == "HELLO")
    }
}
