import SwiftUI
import SwiftData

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
        guard let openAI = container.makeOpenAIClient(),
              let board = container.makeVestaboardClient() else { return }
        do {
            let out = try await MessageGenerator.generate(
                client: openAI,
                model: container.settings.openAIModel,
                userPrompt: snapshot.prompt
            )
            let doc = try VBMLBuilder.build(text: out.text, hints: out.hints)
            try await board.send(doc)
        } catch {
            // ignore failures silently for v1
        }
        await reloadAllSchedules()
    }
}
