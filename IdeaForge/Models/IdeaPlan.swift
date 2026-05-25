import Foundation
import SwiftData

// MARK: - Supporting Codable types

struct Milestone: Codable, Identifiable {
    var id: UUID
    var title: String
    var description: String
    var hoursRequired: Double
    var resources: [Resource]

    init(id: UUID = UUID(), title: String, description: String, hoursRequired: Double, resources: [Resource]) {
        self.id = id
        self.title = title
        self.description = description
        self.hoursRequired = hoursRequired
        self.resources = resources
    }
}

struct Resource: Codable, Identifiable {
    var id: UUID
    var name: String
    var url: String
    var type: String  // e.g. "article", "video", "course", "docs"

    init(id: UUID = UUID(), name: String, url: String, type: String) {
        self.id = id
        self.name = name
        self.url = url
        self.type = type
    }
}

struct DayEntry: Codable, Identifiable {
    var id: UUID
    var day: Int
    var tasks: [String]

    init(id: UUID = UUID(), day: Int, tasks: [String]) {
        self.id = id
        self.day = day
        self.tasks = tasks
    }
}

// MARK: - SwiftData Model

@Model
final class IdeaPlan {
    var generatedAt: Date
    var rawJSON: String
    var totalDays: Int
    var lastUpdatedHours: Double
    var startDate: Date?
    var calendarEventIDs: [String] = []

    // Stored as JSON-encoded Data
    var milestonesData: Data
    var dailyPlanData: Data  // [String: [DayEntry]] keyed by hours string "1","2","4","8"

    var milestones: [Milestone] {
        get { (try? JSONDecoder().decode([Milestone].self, from: milestonesData)) ?? [] }
        set { milestonesData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    // Returns schedule for the given hours/day value.
    // Tries the AI-generated schedule first; falls back to computing one from
    // milestone hours if the stored data is missing or too sparse (< 3 days).
    func schedule(for hoursPerDay: Double) -> [DayEntry] {
        let hrs = max(hoursPerDay, 0.5)
        if let dict = try? JSONDecoder().decode([String: [DayEntry]].self, from: dailyPlanData),
           !dict.isEmpty {
            let keys: [Double] = [1, 2, 4, 8]
            let closest = keys.min(by: { abs($0 - hrs) < abs($1 - hrs) }) ?? 2
            let key = String(Int(closest))
            if let entries = dict[key], entries.count >= 3 {
                return entries
            }
        }
        return buildScheduleFromMilestones(hoursPerDay: hrs)
    }

    private func buildScheduleFromMilestones(hoursPerDay: Double) -> [DayEntry] {
        guard !milestones.isEmpty else { return [] }
        var entries: [DayEntry] = []
        var day = 1
        var dayHoursUsed = 0.0

        for milestone in milestones {
            var remaining = milestone.hoursRequired
            while remaining > 0.01 {
                let available = hoursPerDay - dayHoursUsed
                if available <= 0.01 {
                    day += 1
                    dayHoursUsed = 0
                }
                let chunk = min(remaining, hoursPerDay - dayHoursUsed)
                let taskLabel = remaining < milestone.hoursRequired
                    ? "\(milestone.title) (cont.)"
                    : milestone.title
                if let last = entries.last, last.day == day {
                    let merged = DayEntry(id: last.id, day: day, tasks: last.tasks + [taskLabel])
                    entries[entries.count - 1] = merged
                } else {
                    entries.append(DayEntry(day: day, tasks: [taskLabel]))
                }
                dayHoursUsed += chunk
                remaining -= chunk
                if dayHoursUsed >= hoursPerDay - 0.01 {
                    day += 1
                    dayHoursUsed = 0
                }
            }
        }
        return entries
    }

    init(rawJSON: String, totalDays: Int, lastUpdatedHours: Double, milestones: [Milestone], dailyPlanData: Data) {
        self.generatedAt = Date()
        self.rawJSON = rawJSON
        self.totalDays = totalDays
        self.lastUpdatedHours = lastUpdatedHours
        self.milestonesData = (try? JSONEncoder().encode(milestones)) ?? Data()
        self.dailyPlanData = dailyPlanData
    }

    /// Clears the AI-generated daily schedule so it regenerates from milestones.
    func clearDailyPlanData() {
        dailyPlanData = Data()
    }

    /// Persists a manually-edited schedule for the given hours/day.
    func setSchedule(for hoursPerDay: Double, entries: [DayEntry]) {
        var dict: [String: [DayEntry]] = (try? JSONDecoder().decode([String: [DayEntry]].self, from: dailyPlanData)) ?? [:]
        let key = String(Int(max(hoursPerDay, 1)))
        dict[key] = entries
        dailyPlanData = (try? JSONEncoder().encode(dict)) ?? Data()
    }

    /// Re-encodes the current plan state as JSON for AI refinement prompts.
    func toJSON() -> String {
        struct PlanSnapshot: Encodable {
            let milestones: [Milestone]
            let totalDays: Int
        }
        let snapshot = PlanSnapshot(milestones: milestones, totalDays: totalDays)
        guard let data = try? JSONEncoder().encode(snapshot) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
