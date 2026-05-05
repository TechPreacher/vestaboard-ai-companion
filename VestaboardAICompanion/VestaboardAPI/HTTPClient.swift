import Foundation

struct RetryPolicy: Sendable {
    let maxAttempts: Int
    let delays: [Duration]

    static let `default` = RetryPolicy(maxAttempts: 3, delays: [.milliseconds(250), .seconds(1)])
}

struct HTTPClient: Sendable {
    enum HTTPError: Error, Equatable {
        case status(Int, body: String)
        case decoding(String)
    }

    let session: URLSession
    let retryPolicy: RetryPolicy

    init(session: URLSession = .shared, retryPolicy: RetryPolicy = .default) {
        self.session = session
        self.retryPolicy = retryPolicy
    }

    // MARK: - Private helpers

    private func performRequest(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, resp) = try await session.data(for: request)
        guard let http = resp as? HTTPURLResponse else {
            throw HTTPError.decoding("non-HTTP response")
        }
        return (data, http)
    }

    private func isTransient(statusCode: Int) -> Bool {
        (500..<600).contains(statusCode)
    }

    private func isTransient(error: Error) -> Bool {
        guard let urlError = error as? URLError else { return false }
        switch urlError.code {
        case .timedOut, .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost:
            return true
        default:
            return false
        }
    }

    // MARK: - Public API

    func send<T: Decodable>(_ request: URLRequest, decoder: JSONDecoder = JSONDecoder()) async throws -> T {
        var lastError: Error?
        for attempt in 0..<retryPolicy.maxAttempts {
            if attempt > 0 {
                let delayIndex = attempt - 1
                if delayIndex < retryPolicy.delays.count {
                    try await Task.sleep(for: retryPolicy.delays[delayIndex])
                }
            }
            do {
                let (data, http) = try await performRequest(request)
                guard (200..<300).contains(http.statusCode) else {
                    let statusError = HTTPError.status(http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
                    if isTransient(statusCode: http.statusCode) {
                        lastError = statusError
                        continue
                    }
                    throw statusError
                }
                do {
                    return try decoder.decode(T.self, from: data)
                } catch {
                    throw HTTPError.decoding(String(describing: error))
                }
            } catch let error as HTTPError {
                throw error
            } catch {
                if isTransient(error: error) {
                    lastError = error
                    continue
                }
                throw error
            }
        }
        throw lastError!
    }

    func sendNoBody(_ request: URLRequest) async throws {
        var lastError: Error?
        for attempt in 0..<retryPolicy.maxAttempts {
            if attempt > 0 {
                let delayIndex = attempt - 1
                if delayIndex < retryPolicy.delays.count {
                    try await Task.sleep(for: retryPolicy.delays[delayIndex])
                }
            }
            do {
                let (data, http) = try await performRequest(request)
                guard (200..<300).contains(http.statusCode) else {
                    let statusError = HTTPError.status(http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
                    if isTransient(statusCode: http.statusCode) {
                        lastError = statusError
                        continue
                    }
                    throw statusError
                }
                return
            } catch let error as HTTPError {
                throw error
            } catch {
                if isTransient(error: error) {
                    lastError = error
                    continue
                }
                throw error
            }
        }
        throw lastError!
    }
}
