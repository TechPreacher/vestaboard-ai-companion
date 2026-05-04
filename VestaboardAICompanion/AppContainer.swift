import Foundation
import SwiftData

@MainActor
@Observable
final class AppContainer {
    var settings: AppSettings
    let settingsStore: SettingsStore
    let modelCatalog = ModelCatalog()
    let scheduler = Scheduler()
    let modelContainer: ModelContainer

    init(settingsStore: SettingsStore = SettingsStore()) {
        self.settingsStore = settingsStore
        self.settings = settingsStore.load()
        self.modelContainer = try! SchedulePersistence.makeContainer()
    }

    func saveSettings() throws {
        try settingsStore.save(settings)
    }

    func makeVestaboardClient() -> VestaboardClient? {
        switch settings.backend {
        case .cloud:
            guard let key = settings.cloudReadWriteKey, !key.isEmpty else { return nil }
            return CloudVestaboardClient(apiKey: key)
        case .local:
            guard let key = settings.localAPIKey, let url = settings.localBaseURL else { return nil }
            return LocalVestaboardClient(baseURL: url, apiKey: key)
        }
    }

    func makeOpenAIClient() -> OpenAIClient? {
        guard let key = settings.openAIAPIKey, !key.isEmpty else { return nil }
        return OpenAIClient(apiKey: key)
    }
}
