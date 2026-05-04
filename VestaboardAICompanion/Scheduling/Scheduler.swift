import Foundation

actor Scheduler {
    private var timers: [UUID: Timer] = [:]

    func scheduleOneShot(at date: Date, id: UUID = UUID(), action: @escaping @Sendable () -> Void) {
        let interval = max(0, date.timeIntervalSinceNow)
        let timer = Timer(fire: Date().addingTimeInterval(interval), interval: 0, repeats: false) { _ in
            action()
        }
        RunLoop.main.add(timer, forMode: .common)
        timers[id] = timer
    }

    func cancel(id: UUID) {
        timers[id]?.invalidate()
        timers.removeValue(forKey: id)
    }

    func cancelAll() {
        for t in timers.values { t.invalidate() }
        timers.removeAll()
    }

    /// Reload all schedules: cancel everything and reschedule each enabled schedule's next firing.
    func reload(_ schedules: [ScheduleSnapshot], calendar: Calendar = .current, action: @escaping @Sendable (ScheduleSnapshot) -> Void) {
        cancelAll()
        let now = Date()
        for s in schedules where s.enabled {
            guard let next = s.nextFireDate(after: now, calendar: calendar) else { continue }
            let id = s.id
            scheduleOneShot(at: next, id: id) {
                action(s)
            }
        }
    }
}
