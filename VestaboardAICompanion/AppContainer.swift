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
    private(set) var persistenceError: String?

    init(settingsStore: SettingsStore = SettingsStore()) {
        self.settingsStore = settingsStore
        self.settings = settingsStore.load()
        var fallbackError: String?
        let container: ModelContainer
        do {
            container = try SchedulePersistence.makeContainer()
        } catch {
            fallbackError = "On-disk store failed: \(error). Using in-memory fallback. Schedules will not persist."
            container = try! SchedulePersistence.makeContainer(inMemory: true)
        }
        self.modelContainer = container
        self.persistenceError = fallbackError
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
