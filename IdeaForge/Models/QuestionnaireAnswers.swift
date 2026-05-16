import Foundation

enum ScheduleConsistency: String, Codable, CaseIterable {
    case consistent    = "Very consistent"
    case somewhat      = "Somewhat consistent"
    case inconsistent  = "Very inconsistent"
}

struct QuestionnaireAnswers: Codable {
    var targetDuration: Int  // days
    var scheduleConsistency: ScheduleConsistency
    var dailyAvailability: [Int: Double]?  // day index → hours (for inconsistent schedules)
    var freeformFeedback: String?
}
