import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("AppContainer")
@MainActor
struct AppContainerTests {
    @Test func runPipelineFailsWithoutOpenAIKey() async {
        let suite = "test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let keychain = KeychainStore(service: "test.\(UUID().uuidString)")
        let store = SettingsStore(defaults: defaults, keychain: keychain)
        let container = AppContainer(settingsStore: store)
        await #expect(throws: AppContainer.PipelineError.self) {
            _ = try await container.runPipeline(prompt: "hi")
        }
    }
}
