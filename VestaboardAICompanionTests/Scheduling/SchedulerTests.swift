import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("Scheduler")
struct SchedulerTests {
    @Test func nextFireDateEveryDayAfterTimeRollsToTomorrow() {
        let cal = Calendar(identifier: .gregorian)
        var noon = DateComponents(year: 2026, month: 5, day: 4, hour: 12, minute: 0)
        let now = cal.date(from: noon)!
        let s = Schedule(name: "x", prompt: "p", hour: 9, minute: 0)
        let next = s.nextFireDate(after: now, calendar: cal)
        let nextComps = cal.dateComponents([.year,.month,.day,.hour,.minute], from: next!)
        #expect(nextComps.day == 5)
        #expect(nextComps.hour == 9)
    }

    @Test func nextFireDateRespectsWeekdays() {
        let cal = Calendar(identifier: .gregorian)
        let mondayNoon = cal.date(from: DateComponents(year: 2026, month: 5, day: 4, hour: 12))!
        // Monday=2 in Calendar (Sun=1). Schedule only fires Tue+Thu.
        let s = Schedule(name: "x", prompt: "p", hour: 9, minute: 0, weekdays: [3, 5])
        let next = s.nextFireDate(after: mondayNoon, calendar: cal)
        let weekday = cal.component(.weekday, from: next!)
        #expect(weekday == 3) // Tuesday
    }

    @Test func schedulerFiresActionAtNextDate() async throws {
        let scheduler = Scheduler()
        nonisolated(unsafe) var fired = 0
        let fireDate = Date().addingTimeInterval(0.05)
        await scheduler.scheduleOneShot(at: fireDate) {
            fired += 1
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(fired == 1)
    }
}
