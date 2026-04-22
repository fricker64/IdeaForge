import Foundation

// MARK: - AI Response shape (matches the JSON the LLM returns)

struct PlanResponse: Codable {
    let title: String
    let summary: String
    let estimatedTotalHours: Double
    let milestones: [PlanMilestone]
    let dailyPlanByHours: [String: [PlanDayEntry]]
}

struct PlanMilestone: Codable {
    let title: String
    let description: String
    let hoursRequired: Double
    let resources: [PlanResource]
}

struct PlanResource: Codable {
    let name: String
    let url: String
    let type: String
}

struct PlanDayEntry: Codable {
    let day: Int
    let tasks: [String]
}

// MARK: - Conversion helpers

extension PlanResponse {
    func toMilestones() -> [Milestone] {
        milestones.map {
            Milestone(
                title: $0.title,
                description: $0.description,
                hoursRequired: $0.hoursRequired,
                resources: $0.resources.map { r in
                    Resource(name: r.name, url: r.url, type: r.type)
                }
            )
        }
    }

    func toDailyPlanData() -> Data {
        let converted: [String: [DayEntry]] = dailyPlanByHours.mapValues { entries in
            entries.map { DayEntry(day: $0.day, tasks: $0.tasks) }
        }
        return (try? JSONEncoder().encode(converted)) ?? Data()
    }

    var totalDays: Int {
        let maxDays = dailyPlanByHours.values
            .flatMap { $0 }
            .map(\.day)
            .max() ?? 0
        return maxDays
    }
}

// MARK: - OpenAI API wrappers

struct OpenAIChatRequest: Encodable {
    let model: String
    let messages: [OpenAIMessage]
    let responseFormat: ResponseFormat?

    enum CodingKeys: String, CodingKey {
        case model, messages
        case responseFormat = "response_format"
    }
}

struct OpenAIMessage: Codable {
    let role: String
    let content: String
}

struct ResponseFormat: Encodable {
    let type: String  // "json_object"
}

struct OpenAIChatResponse: Decodable {
    let choices: [OpenAIChoice]
}

struct OpenAIChoice: Decodable {
    let message: OpenAIMessage
}

// MARK: - Claude API wrappers

struct ClaudeRequest: Encodable {
    let model: String
    let maxTokens: Int
    let system: String
    let messages: [ClaudeMessage]

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case system, messages
    }
}

struct ClaudeMessage: Encodable {
    let role: String
    let content: String
}

struct ClaudeResponse: Decodable {
    let content: [ClaudeContent]
}

struct ClaudeContent: Decodable {
    let type: String
    let text: String
}
