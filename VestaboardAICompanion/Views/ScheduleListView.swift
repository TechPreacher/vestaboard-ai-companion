import SwiftUI
import SwiftData
import OSLog

private let log = Logger(subsystem: "com.corti.VestaboardAICompanion", category: "scheduler")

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
                            if let status = s.lastFireStatus, let when = s.lastFiredAt {
                                Text("Last: \(status) (\(when.formatted(date: .omitted, time: .shortened)))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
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
            Task { await fire(snapshot: snapshot) }
        }
    }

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
        let id = snapshot.id
        let predicate = #Predicate<Schedule> { $0.id == id }
        let descriptor = FetchDescriptor<Schedule>(predicate: predicate)
        if let s = (try? context.fetch(descriptor))?.first {
            s.lastFireStatus = result
            s.lastFiredAt = .now
            try? context.save()
        }
        await reloadScheduler()
    }
}
