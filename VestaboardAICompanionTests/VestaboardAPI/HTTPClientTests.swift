import Testing
import Foundation
@testable import VestaboardAICompanion

final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
    nonisolated(unsafe) static var callCount: Int = 0
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let handler = Self.handler else { fatalError("no handler") }
        Self.callCount += 1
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

let fastRetryPolicy = RetryPolicy(maxAttempts: 3, delays: [.milliseconds(1), .milliseconds(1)])

@Suite("HTTPClient")
struct HTTPClientTests {
    @Test func sendsRequestAndDecodesJSON() async throws {
        struct Resp: Decodable, Equatable { let ok: Bool }
        StubURLProtocol.callCount = 0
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
        StubURLProtocol.callCount = 0
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (r, Data("err".utf8))
        }
        let client = HTTPClient(session: makeStubSession(), retryPolicy: fastRetryPolicy)
        await #expect(throws: HTTPClient.HTTPError.self) {
            let _: [String: String] = try await client.send(
                URLRequest(url: URL(string: "https://example.com")!)
            )
        }
    }

    @Test func retriesOn500ThenSucceeds() async throws {
        struct Resp: Decodable, Equatable { let ok: Bool }
        StubURLProtocol.callCount = 0
        StubURLProtocol.handler = { req in
            if StubURLProtocol.callCount == 1 {
                let r = HTTPURLResponse(url: req.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
                return (r, Data("err".utf8))
            } else {
                let r = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (r, #"{"ok":true}"#.data(using: .utf8)!)
            }
        }
        let client = HTTPClient(session: makeStubSession(), retryPolicy: fastRetryPolicy)
        let result: Resp = try await client.send(
            URLRequest(url: URL(string: "https://example.com")!)
        )
        #expect(result == Resp(ok: true))
        #expect(StubURLProtocol.callCount == 2)
    }

    @Test func doesNotRetryOn4xx() async {
        StubURLProtocol.callCount = 0
        StubURLProtocol.handler = { req in
            let r = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (r, Data("unauthorized".utf8))
        }
        let client = HTTPClient(session: makeStubSession(), retryPolicy: fastRetryPolicy)
        await #expect(throws: HTTPClient.HTTPError.self) {
            let _: [String: String] = try await client.send(
                URLRequest(url: URL(string: "https://example.com")!)
            )
        }
        #expect(StubURLProtocol.callCount == 1)
    }
}
