import Testing
import Foundation
@testable import VestaboardAICompanion

final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let handler = Self.handler else { fatalError("no handler") }
        let (resp, data) = handler(request)
        client?.urlProtocol(self, didReceive: resp, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

func makeStubSession() -> URLSession {
    let cfg = URLSessionConfiguration.ephemeral
    cfg.protocolClasses = [StubURLProtocol.self]
    return URLSession(configuration: cfg)
}

@Suite("HTTPClient")
struct HTTPClientTests {
    @Test func sendsRequestAndDecodesJSON() async throws {
        struct Resp: Decodable, Equatable { let ok: Bool }
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (r, #"{"ok":true}"#.data(using: .utf8)!)
        }
        let client = HTTPClient(session: makeStubSession())
        let result: Resp = try await client.send(
            URLRequest(url: URL(string: "https://example.com")!)
        )
        #expect(result == Resp(ok: true))
    }

    @Test func throwsOnNon2xx() async {
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (r, Data("err".utf8))
        }
        let client = HTTPClient(session: makeStubSession())
        await #expect(throws: HTTPClient.HTTPError.self) {
            let _: [String: String] = try await client.send(
                URLRequest(url: URL(string: "https://example.com")!)
            )
        }
    }
}
