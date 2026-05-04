import Foundation

enum VestaboardError: Error, Equatable {
    case notConfigured
    case invalidLocalURL
}

protocol VestaboardClient: Sendable {
    func send(_ document: VBMLDocument) async throws
}
