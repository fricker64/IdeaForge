import Foundation

final class PlanRefinementService {
    static let shared = PlanRefinementService()
    private init() {}

    func refinePlan(
        plan: IdeaPlan,
        idea: Idea,
        answers: QuestionnaireAnswers,
        provider: AIProvider
    ) async throws -> (milestones: [Milestone], dailyPlanData: Data, totalDays: Int) {
        let currentPlanJSON = plan.toJSON()
        let speedInfo: String
        if let profile = SpeedProfile.load() {
            let breakdown = profile.speeds.map { "\($0.key): \($0.value)x" }.joined(separator: ", ")
            speedInfo = "User speed profile: \(breakdown)"
        } else {
            let v = UserDefaults.standard.double(forKey: "velocityFactor")
            speedInfo = "User velocity factor: \(v > 0 ? v : 1.0)x"
        }

        let systemPrompt = """
        You are a project planning assistant. The user has an existing plan and wants to refine it based on new constraints. \
        Revise the plan to fit their updated schedule and preferences. \
        Return a JSON object with these keys: "title" (string), "summary" (string), "milestones" (array of objects with "title", "description", "hoursRequired", "resources"), \
        and "dailyPlanByHours" (object with keys "1","2","4","8" each mapping to an array of {"day": int, "tasks": [string]}). \
        Return ONLY the JSON object, no markdown fences.
        """

        var userParts: [String] = []
        userParts.append("Original idea: \(idea.rawText)")
        userParts.append("Current plan:\n\(currentPlanJSON)")
        userParts.append("Target duration: \(answers.targetDuration) days")
        userParts.append("Schedule consistency: \(answers.scheduleConsistency.rawValue)")

        if let availability = answers.dailyAvailability, !availability.isEmpty {
            let desc = availability.sorted(by: { $0.key < $1.key })
                .map { "Day \($0.key): \($0.value)h" }
                .joined(separator: ", ")
            userParts.append("Daily availability: \(desc)")
        }

        userParts.append("Hours per day: \(idea.hoursPerDay)")
        userParts.append(speedInfo)

        if let feedback = answers.freeformFeedback, !feedback.isEmpty {
            userParts.append("User's specific requests: \(feedback)")
        }

        let userInput = userParts.joined(separator: "\n\n")

        let rawResponse: String
        switch provider {
        case .openAI:
            rawResponse = try await OpenAIService.shared.call(systemPrompt: systemPrompt, userInput: userInput)
        case .claude:
            rawResponse = try await ClaudeService.shared.call(systemPrompt: systemPrompt, userInput: userInput)
        }

        let jsonString = PipelineService.extractJSON(rawResponse)
        guard let data = jsonString.data(using: .utf8) else {
            throw AIServiceError.jsonParsingFailed
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let planResponse = try decoder.decode(PlanResponse.self, from: data)

        let milestones = planResponse.toMilestones()
        let dailyPlanData = planResponse.toDailyPlanData()
        let totalDays = planResponse.dailyPlanByHours["2"]?.count
            ?? Int(ceil(milestones.map(\.hoursRequired).reduce(0, +) / max(idea.hoursPerDay, 0.5)))

        return (milestones, dailyPlanData, totalDays)
    }
}
