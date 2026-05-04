import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("SettingsStore")
struct SettingsStoreTests {
    func makeStore() -> (SettingsStore, UserDefaults, KeychainStore) {
        let suite = "test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let keychain = KeychainStore(service: "test.\(UUID().uuidString)")
        return (SettingsStore(defaults: defaults, keychain: keychain), defaults, keychain)
    }

    @Test func defaultsWhenEmpty() {
        let (store, _, _) = makeStore()
        let s = store.load()
        #expect(s.backend == .cloud)
        #expect(s.openAIModel == "gpt-4o-mini")
        #expect(s.cloudReadWriteKey == nil)
        #expect(s.localAPIKey == nil)
        #expect(s.localBaseURL == nil)
        #expect(s.openAIAPIKey == nil)
    }

    @Test func saveAndLoad() throws {
        let (store, _, _) = makeStore()
        var s = store.load()
        s.backend = .local
        s.openAIModel = "gpt-4o"
        s.cloudReadWriteKey = "rw-123"
        s.openAIAPIKey = "sk-abc"
        s.localBaseURL = URL(string: "http://192.168.1.50:7000")
        s.localAPIKey = "local-key"
        try store.save(s)

        let reloaded = store.load()
        #expect(reloaded.backend == .local)
        #expect(reloaded.openAIModel == "gpt-4o")
        #expect(reloaded.cloudReadWriteKey == "rw-123")
        #expect(reloaded.openAIAPIKey == "sk-abc")
        #expect(reloaded.localBaseURL?.absoluteString == "http://192.168.1.50:7000")
        #expect(reloaded.localAPIKey == "local-key")
    }
}
