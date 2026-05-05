import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("KeychainStore")
struct KeychainStoreTests {
    let service = "com.corti.VestaboardAICompanion.tests.\(UUID().uuidString)"

    @Test func setAndGetRoundTrip() throws {
        let store = KeychainStore(service: service)
        try store.set("secret-value", for: "openai_api_key")
        #expect(try store.get("openai_api_key") == "secret-value")
    }

    @Test func getMissingReturnsNil() throws {
        let store = KeychainStore(service: service)
        #expect(try store.get("nonexistent") == nil)
    }

    @Test func overwriteExistingKey() throws {
        let store = KeychainStore(service: service)
        try store.set("v1", for: "k")
        try store.set("v2", for: "k")
        #expect(try store.get("k") == "v2")
    }

    @Test func deleteRemoves() throws {
        let store = KeychainStore(service: service)
        try store.set("x", for: "k")
        try store.delete("k")
        #expect(try store.get("k") == nil)
    }
}
