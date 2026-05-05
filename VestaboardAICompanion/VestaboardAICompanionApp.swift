import SwiftUI
import SwiftData
import OSLog

private let log = Logger(subsystem: "com.corti.VestaboardAICompanion", category: "scheduler")

@main
struct VestaboardAICompanionApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        Window("Vestaboard AI Companion", id: "main") {
            RootView()
                .environment(container)
                .modelContainer(container.modelContainer)
                .task {
                    await reloadAllSchedules()
                }
        }

        MenuBarExtra("Vestaboard AI", systemImage: "rectangle.split.3x3") {
            MenuBarView()
                .environment(container)
        }
        .menuBarExtraStyle(.window)
    }

    @MainActor
    private func reloadAllSchedules() async {
        let context = ModelContext(container.modelContainer)
        let descriptor = FetchDescriptor<Schedule>()
        let all = (try? context.fetch(descriptor)) ?? []
        let snapshots = all.map { ScheduleSnapshot(schedule: $0) }
        await container.scheduler.reload(snapshots) { snapshot in
            Task { await fire(snapshot: snapshot) }
        }
    }

    @MainActor
    private func fire(snapshot: ScheduleSnapshot) async {
        let result: String
        do {
            let sent = try await container.runPipeline(prompt: snapshot.prompt)
            result = "Sent: \(sent)"
            log.info("schedule \(snapshot.id) fired ok")
        } catch {
            result = "Failed: \(error.localizedDescription)"
            log.error("schedule \(snapshot.id) failed: \(error.localizedDescription)")
        }
        // Persist last-fire info to the matching Schedule record.
        let context = ModelContext(container.modelContainer)
        let id = snapshot.id
        let predicate = #Predicate<Schedule> { $0.id == id }
        let fetchDescriptor = FetchDescriptor<Schedule>(predicate: predicate)
        if let s = (try? context.fetch(fetchDescriptor))?.first {
            s.lastFireStatus = result
            s.lastFiredAt = .now
            try? context.save()
        }
        await reloadAllSchedules()
    }
}
