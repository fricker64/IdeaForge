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

    // Stored as JSON-encoded Data
    var milestonesData: Data
    var dailyPlanData: Data  // [String: [DayEntry]] keyed by hours string "1","2","4","8"

    var milestones: [Milestone] {
        get { (try? JSONDecoder().decode([Milestone].self, from: milestonesData)) ?? [] }
        set { milestonesData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    // Returns schedule for the closest supported hours/day value
    func schedule(for hoursPerDay: Double) -> [DayEntry] {
        guard let dict = try? JSONDecoder().decode([String: [DayEntry]].self, from: dailyPlanData) else {
            return []
        }
        let keys: [Double] = [1, 2, 4, 8]
        let closest = keys.min(by: { abs($0 - hoursPerDay) < abs($1 - hoursPerDay) }) ?? 2
        let key = String(Int(closest))
        return dict[key] ?? []
    }

    init(rawJSON: String, totalDays: Int, lastUpdatedHours: Double, milestones: [Milestone], dailyPlanData: Data) {
        self.generatedAt = Date()
        self.rawJSON = rawJSON
        self.totalDays = totalDays
        self.lastUpdatedHours = lastUpdatedHours
        self.milestonesData = (try? JSONEncoder().encode(milestones)) ?? Data()
        self.dailyPlanData = dailyPlanData
    }
}
