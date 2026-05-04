import Foundation
import SwiftData

/// A Sendable value-type snapshot of a Schedule used to cross actor boundaries.
struct ScheduleSnapshot: Sendable {
    let id: UUID
    let name: String
    let prompt: String
    let hour: Int
    let minute: Int
    let weekdays: [Int]
    let enabled: Bool
    let createdAt: Date

    init(schedule: Schedule) {
        self.id = schedule.id
        self.name = schedule.name
        self.prompt = schedule.prompt
        self.hour = schedule.hour
        self.minute = schedule.minute
        self.weekdays = schedule.weekdays
        self.enabled = schedule.enabled
        self.createdAt = schedule.createdAt
    }

    func nextFireDate(after date: Date, calendar: Calendar = .current) -> Date? {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        if weekdays.isEmpty {
            return calendar.nextDate(after: date, matching: components, matchingPolicy: .nextTime)
        }
        return weekdays
            .compactMap { wd -> Date? in
                var c = components
                c.weekday = wd
                return calendar.nextDate(after: date, matching: c, matchingPolicy: .nextTime)
            }
            .min()
    }
}

@Model
final class Schedule {
    var id: UUID
    var name: String
    var prompt: String
    var hour: Int
    var minute: Int
    /// 1 = Sunday ... 7 = Saturday (Calendar component). Empty = every day.
    var weekdays: [Int]
    var enabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         name: String,
         prompt: String,
         hour: Int,
         minute: Int,
         weekdays: [Int] = [],
         enabled: Bool = true,
         createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.prompt = prompt
        self.hour = hour
        self.minute = minute
        self.weekdays = weekdays
        self.enabled = enabled
        self.createdAt = createdAt
    }

    func nextFireDate(after date: Date, calendar: Calendar = .current) -> Date? {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        if weekdays.isEmpty {
            return calendar.nextDate(after: date, matching: components, matchingPolicy: .nextTime)
        }
        return weekdays
            .compactMap { wd -> Date? in
                var c = components
                c.weekday = wd
                return calendar.nextDate(after: date, matching: c, matchingPolicy: .nextTime)
            }
            .min()
    }
}
