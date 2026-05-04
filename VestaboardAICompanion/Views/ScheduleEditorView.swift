import SwiftUI
import SwiftData

struct ScheduleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var schedule: Schedule

    private let weekdayNames = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]

    var body: some View {
        Form {
            TextField("Name", text: $schedule.name)
            TextField("Prompt", text: $schedule.prompt, axis: .vertical).lineLimit(2...6)
            Stepper("Hour: \(schedule.hour)", value: $schedule.hour, in: 0...23)
            Stepper("Minute: \(schedule.minute)", value: $schedule.minute, in: 0...59)
            Toggle("Enabled", isOn: $schedule.enabled)
            Section("Days (none = every day)") {
                ForEach(1...7, id: \.self) { day in
                    Toggle(weekdayNames[day-1], isOn: Binding(
                        get: { schedule.weekdays.contains(day) },
                        set: { isOn in
                            if isOn { schedule.weekdays = Array(Set(schedule.weekdays + [day])).sorted() }
                            else { schedule.weekdays.removeAll { $0 == day } }
                        }
                    ))
                }
            }
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 420, minHeight: 480)
    }
}
