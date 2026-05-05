import Foundation

@MainActor
@Observable
final class ModelCatalog {
    static let defaultModels = [
        "gpt-4o-mini", "gpt-4o", "gpt-4.1-mini", "gpt-4.1", "o4-mini"
    ]

    private(set) var ids: [String] = ModelCatalog.defaultModels

    func refresh(client: OpenAIClient) async {
        do {
            let fetched = try await client.listModels()
                .filter { $0.hasPrefix("gpt-") || $0.hasPrefix("o") }
                .sorted()
            if !fetched.isEmpty {
                self.ids = Array(Set(Self.defaultModels + fetched)).sorted()
            }
        } catch {
            // Keep defaults on failure.
        }
    }
}
