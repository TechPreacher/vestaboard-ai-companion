import Foundation
import SwiftData

enum SchedulePersistence {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let config = ModelConfiguration("Schedules", isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: Schedule.self, configurations: config)
    }
}
