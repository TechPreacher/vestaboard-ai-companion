import Foundation

final class SettingsStore: @unchecked Sendable {
    private let defaults: UserDefaults
    private let keychain: KeychainStore

    private enum Keys {
        static let backend = "backend"
        static let openAIModel = "openAIModel"
        static let localBaseURL = "localBaseURL"
        static let defaultPrompt = "defaultPrompt"
        static let cloudKey = "cloud_read_write_key"
        static let localKey = "local_api_key"
        static let openAIKey = "openai_api_key"
    }

    init(defaults: UserDefaults = .standard,
         keychain: KeychainStore = KeychainStore(service: "com.corti.VestaboardAICompanion")) {
        self.defaults = defaults
        self.keychain = keychain
    }

    func load() -> AppSettings {
        var s = AppSettings()
        if let raw = defaults.string(forKey: Keys.backend), let b = APIBackend(rawValue: raw) {
            s.backend = b
        }
        if let m = defaults.string(forKey: Keys.openAIModel) { s.openAIModel = m }
        if let urlStr = defaults.string(forKey: Keys.localBaseURL), let u = URL(string: urlStr) {
            s.localBaseURL = u
        }
        if let p = defaults.string(forKey: Keys.defaultPrompt) { s.defaultPrompt = p }
        s.cloudReadWriteKey = (try? keychain.get(Keys.cloudKey)) ?? nil
        s.localAPIKey = (try? keychain.get(Keys.localKey)) ?? nil
        s.openAIAPIKey = (try? keychain.get(Keys.openAIKey)) ?? nil
        return s
    }

    func save(_ s: AppSettings) throws {
        defaults.set(s.backend.rawValue, forKey: Keys.backend)
        defaults.set(s.openAIModel, forKey: Keys.openAIModel)
        defaults.set(s.localBaseURL?.absoluteString, forKey: Keys.localBaseURL)
        defaults.set(s.defaultPrompt, forKey: Keys.defaultPrompt)
        try writeOrDelete(s.cloudReadWriteKey, key: Keys.cloudKey)
        try writeOrDelete(s.localAPIKey, key: Keys.localKey)
        try writeOrDelete(s.openAIAPIKey, key: Keys.openAIKey)
    }

    private func writeOrDelete(_ value: String?, key: String) throws {
        if let v = value, !v.isEmpty {
            try keychain.set(v, for: key)
        } else {
            try keychain.delete(key)
        }
    }
}
