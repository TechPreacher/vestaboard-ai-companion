import SwiftUI
import SwiftData

struct ScheduleListView: View {
    @Environment(AppContainer.self) private var container
    @Environment(\.modelContext) private var context
    @Query(sort: \Schedule.createdAt) private var schedules: [Schedule]
    @State private var editing: Schedule?

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Schedules").font(.title2).bold()
                Spacer()
                Button {
                    let s = Schedule(name: "New Schedule",
                                     prompt: container.settings.defaultPrompt,
                                     hour: 9, minute: 0)
                    context.insert(s)
                    try? context.save()
                    editing = s
                    Task { await reloadScheduler() }
                } label: { Image(systemName: "plus") }
            }

            List {
                ForEach(schedules) { s in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(s.name).bold()
                            Text(String(format: "%02d:%02d %@",
                                        s.hour, s.minute,
                                        s.weekdays.isEmpty ? "daily" : weekdayLabel(s.weekdays)))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { s.enabled },
                            set: { v in
                                s.enabled = v
                                try? context.save()
                                Task { await reloadScheduler() }
                            }
                        ))
                        .labelsHidden()
                        Button("Edit") { editing = s }
                        Button(role: .destructive) {
                            context.delete(s)
                            try? context.save()
                            Task { await reloadScheduler() }
                        } label: { Image(systemName: "trash") }
                    }
                }
            }
        }
        .padding()
        .frame(minWidth: 480, minHeight: 360)
        .sheet(item: $editing) { s in
            ScheduleEditorView(schedule: s)
                .onDisappear {
                    try? context.save()
                    Task { await reloadScheduler() }
                }
        }
    }

    private func weekdayLabel(_ days: [Int]) -> String {
        let names = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        return days.sorted().map { names[$0-1] }.joined(separator: ",")
    }

    private func reloadScheduler() async {
        // Capture only Sendable value-type fields before crossing the actor boundary.
        let snapshots = schedules.map { ScheduleSnapshot(schedule: $0) }
        await container.scheduler.reload(snapshots) { snapshot in
            let prompt = snapshot.prompt
            Task { @MainActor in await fire(prompt: prompt) }
        }
    }

    private func fire(prompt: String) async {
        guard let openAI = container.makeOpenAIClient(),
              let board = container.makeVestaboardClient() else { return }
        do {
            let out = try await MessageGenerator.generate(
                client: openAI,
                model: container.settings.openAIModel,
                userPrompt: prompt
            )
            let doc = try VBMLBuilder.build(text: out.text, hints: out.hints)
            try await board.send(doc)
        } catch {
            // TODO: surface to UI later (see Task 18 if added)
        }
        await reloadScheduler()
    }
}
