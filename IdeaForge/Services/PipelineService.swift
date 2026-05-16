import Foundation
import SwiftData

final class PipelineService {
    static let shared = PipelineService()
    private init() {}

    // MARK: - Stage Definitions

    private let stageDefs: [(type: String, title: String)] = [
        ("clarifier",         "Clarifier"),
        ("scopeDefiner",      "Scope Definer"),
        ("approachSelector",  "Approach Selector"),
        ("taskOrchestrator",  "Task Orchestrator")
    ]

    // MARK: - Initial Stage Prompts

    private let clarifierSystemPrompt = """
    You are an expert at sharpening vague ideas into concrete directions. Given an idea, reason about: what problem it actually solves, who it's for, what the minimum proof-of-concept looks like, and what the biggest risks are.

    Decide how many meaningfully distinct directions exist for this idea — usually 2 to 4. Only add a direction if it represents a genuinely different path; do not pad with minor variations.

    Output ONLY this JSON structure:
    {
      "summary": "sharpened 1-sentence problem statement",
      "coreInsight": "what this idea is really about beneath the surface",
      "directions": [
        {"id":"A","title":"direction name","description":"what this path explores","pros":["pro 1"],"cons":["con 1"]},
        {"id":"B","title":"...","description":"...","pros":["..."],"cons":["..."]}
      ],
      "risks": ["risk 1", "risk 2"],
      "nextStagePrompt": "Write the optimal system prompt for a Scope Definer stage that receives the chosen direction and defines what is in/out of scope, success criteria, and scope variants. Be specific to this idea's domain and the nuances you identified. The Scope Definer must output JSON with exactly these keys: chosenDirection, coreFeatures, niceToHave, outOfScope, successCriteria, scopeVariants (array of objects with id/label/description), nextStagePrompt."
    }
    Respond ONLY with valid JSON.
    """

    // MARK: - Build initial pipeline stages for an idea

    func makeStages(for idea: Idea) -> [PipelineStage] {
        let stages = stageDefs.enumerated().map { i, def in
            PipelineStage(
                index: i,
                stageType: def.type,
                stageTitle: def.title,
                systemPrompt: i == 0 ? clarifierSystemPrompt : "",
                userInput: i == 0 ? "Here is my idea:\n\n\(idea.rawText)" : ""
            )
        }
        return stages
    }

    // MARK: - Run a stage

    @MainActor
    func runStage(_ stage: PipelineStage, provider: AIProvider) async throws {
        stage.status = "running"
        let raw = try await callAI(
            systemPrompt: stage.systemPrompt,
            userInput: stage.userInput,
            provider: provider
        )
        stage.rawOutput = Self.extractJSON(raw)

        // Determine if this stage has user choices or auto-advances
        switch stage.stageType {
        case "clarifier", "scopeDefiner", "approachSelector":
            stage.status = "awaitingChoice"
        case "taskOrchestrator":
            stage.status = "complete"
        default:
            stage.status = "complete"
        }
    }

    // MARK: - User picks a choice and pipeline advances

    @MainActor
    func pickChoice(choiceId: String, stage: PipelineStage, run: PipelineRun, idea: Idea, context: ModelContext) {
        stage.selectedChoiceId = choiceId
        stage.status = "complete"

        let nextIndex = stage.index + 1
        guard nextIndex < run.sortedStages.count else {
            run.status = "complete"
            try? context.save()
            return
        }

        let nextStage = run.sortedStages[nextIndex]
        run.currentStageIndex = nextIndex

        // Combine AI's context-aware guidance with our hardcoded schema requirement.
        // The AI's nextStagePrompt gives domain-specific direction; appending the schema
        // prompt at the end guarantees the exact JSON field names our structs expect.
        let schema = defaultPromptFor(stageType: nextStage.stageType)
        let aiContext = extractNextStagePrompt(from: stage.rawOutput) ?? ""
        nextStage.systemPrompt = aiContext.isEmpty ? schema : "\(aiContext)\n\n\(schema)"
        nextStage.userInput = buildUserInput(for: nextStage, choiceId: choiceId, completedStage: stage, idea: idea, allStages: run.sortedStages)

        try? context.save()
    }

    // MARK: - Re-run a stage (clears downstream stages)

    @MainActor
    func rerunStage(_ stage: PipelineStage, run: PipelineRun, context: ModelContext) {
        // Reset this stage
        stage.rawOutput = ""
        stage.selectedChoiceId = nil
        stage.status = "pending"

        // Clear all downstream stages
        for downstream in run.sortedStages where downstream.index > stage.index {
            downstream.rawOutput = ""
            downstream.selectedChoiceId = nil
            downstream.status = "pending"
            downstream.systemPrompt = ""
            downstream.userInput = ""
        }

        run.currentStageIndex = stage.index
        run.status = "running"
        try? context.save()
    }

    // MARK: - Save final stage output as IdeaPlan

    @MainActor
    func saveFinalPlan(run: PipelineRun, idea: Idea, context: ModelContext) throws {
        guard let finalStage = run.sortedStages.last,
              !finalStage.rawOutput.isEmpty,
              let jsonData = finalStage.rawOutput.data(using: .utf8) else { return }

        let planResponse = try JSONDecoder().decode(PlanResponse.self, from: jsonData)
        let plan = IdeaPlan(
            rawJSON: finalStage.rawOutput,
            totalDays: planResponse.totalDays,
            lastUpdatedHours: idea.hoursPerDay,
            milestones: planResponse.toMilestones(),
            dailyPlanData: planResponse.toDailyPlanData()
        )
        context.insert(plan)
        idea.plan = plan
        idea.updatedAt = Date()
        run.status = "complete"
        try context.save()
    }

    // MARK: - Private helpers

    private func callAI(systemPrompt: String, userInput: String, provider: AIProvider) async throws -> String {
        switch provider {
        case .openAI:
            return try await OpenAIService.shared.call(systemPrompt: systemPrompt, userInput: userInput)
        case .claude:
            return try await ClaudeService.shared.call(systemPrompt: systemPrompt, userInput: userInput)
        }
    }

    private func extractNextStagePrompt(from rawJSON: String) -> String? {
        guard let data = rawJSON.data(using: .utf8),
              let obj = try? JSONDecoder().decode([String: AnyCodable].self, from: data) else { return nil }
        // Accept both camelCase and snake_case field names
        for key in ["nextStagePrompt", "next_stage_prompt"] {
            if case let .string(prompt) = obj[key] { return prompt }
        }
        return nil
    }

    private func buildUserInput(for nextStage: PipelineStage, choiceId: String, completedStage: PipelineStage, idea: Idea, allStages: [PipelineStage]) -> String {
        var parts: [String] = ["Original idea: \(idea.rawText)\n"]

        // Summarise all completed stages
        for stage in allStages where stage.index < nextStage.index {
            parts.append("--- \(stage.stageTitle) output ---\n\(stage.rawOutput)")
            if let choice = stage.selectedChoiceId {
                parts.append("User chose: \(choice)")
            }
        }

        parts.append("\nNow proceed to \(nextStage.stageTitle). The user chose option: \(choiceId)")

        // For the Task Orchestrator, include the user's work pace so time estimates are calibrated
        if nextStage.stageType == "taskOrchestrator" {
            if let profile = SpeedProfile.load() {
                let breakdown = profile.speeds.map { "\($0.key): \($0.value)x" }.joined(separator: ", ")
                parts.append("User speed profile: \(breakdown). Average pace: \(String(format: "%.2f", profile.averageFactor))x. Scale time estimates per category — coding tasks use the coding factor, design tasks use the design factor, etc.")
            } else {
                let velocity = UserDefaults.standard.double(forKey: "velocityFactor")
                let factor = velocity > 0 ? velocity : 1.0
                if factor != 1.0 {
                    let pct = Int(factor * 100)
                    parts.append("User pace note: This person works at approximately \(pct)% of average speed for this domain. Scale all time estimates accordingly — if a typical developer takes X hours, this user will take X / \(factor) hours.")
                }
            }
        }

        return parts.joined(separator: "\n\n")
    }

    /// Strips markdown fences and any surrounding prose, returning just the JSON object.
    static func extractJSON(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // Strip code fences
        if s.hasPrefix("```json") { s = String(s.dropFirst(7)) }
        else if s.hasPrefix("```") { s = String(s.dropFirst(3)) }
        if s.hasSuffix("```") { s = String(s.dropLast(3)) }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        // Pull the outermost { … } in case there's prose before/after
        if let start = s.firstIndex(of: "{"), let end = s.lastIndex(of: "}") {
            return String(s[start...end])
        }
        return s
    }

    private func defaultPromptFor(stageType: String) -> String {
        switch stageType {
        case "scopeDefiner":
            return """
            You are a scope definition expert. Based on the chosen direction and original idea, define the project scope and propose scope variants. Decide how many scope variants make sense for this idea — usually 2 to 3 (e.g. minimal/standard/full, or MVP/production, or prototype/pilot/scale). Only include variants that represent meaningfully different commitments; do not pad with minor differences.
            Output JSON with exactly these keys:
            chosenDirection (string), coreFeatures (string array), niceToHave (string array), outOfScope (string array), successCriteria (string array), scopeVariants (array of {id, label, description}), nextStagePrompt (string).
            The nextStagePrompt must instruct an Approach Selector to propose technical approaches for the chosen scope and output JSON with exactly these keys: approaches (array of {id,title,description,techStack,pros,cons,estimatedHours}), recommendation (string), nextStagePrompt (string).
            Respond ONLY with valid JSON.
            """
        case "approachSelector":
            return """
            You are a technical architect. Based on the scope provided, propose the right number of technical approaches — usually 2 to 3. Only include an approach if it represents a meaningfully different architecture or technology choice; do not pad with minor variations.
            Output JSON with exactly these keys:
            approaches (array of {id, title, description, techStack (string array), pros (string array), cons (string array), estimatedHours (integer)}), recommendation (string — the id of the recommended approach), nextStagePrompt (string).
            The nextStagePrompt must instruct a Task Orchestrator to break the chosen approach into atomic dependency-ordered tasks and output JSON with exactly these keys: title, summary, estimatedTotalHours, milestones (array of {title,description,hoursRequired,resources:[{name,url,type}]}), dailyPlanByHours (object with keys "1","2","4","8" each an array of {day,tasks}).
            Respond ONLY with valid JSON.
            """
        case "taskOrchestrator":
            return """
            You are a task orchestrator. Break the chosen approach into a realistic, dependency-ordered implementation plan.
            Output JSON with exactly these keys:
            {
              "title": "project title",
              "summary": "one sentence describing what will be built",
              "estimatedTotalHours": <number>,
              "milestones": [
                {"title": "...", "description": "...", "hoursRequired": <number>, "resources": [{"name":"...","url":"...","type":"docs|video|course|article"}]}
              ],
              "dailyPlanByHours": {
                "4": [{"day": 1, "tasks": ["task description", "..."]}, {"day": 2, "tasks": [...]}]
              }
            }
            Rules:
            - milestones hoursRequired must sum to estimatedTotalHours
            - Only generate the "4" hours/day schedule — the app handles other rates
            - The "4" schedule must have ceil(estimatedTotalHours/4) entries (one per day), covering all work
            - Each day should have 2-4 concrete tasks
            Respond ONLY with valid JSON.
            """
        default:
            return ""
        }
    }
}

// MARK: - Minimal AnyCodable for extracting nextStagePrompt

private enum AnyCodable: Codable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([AnyCodable])
    case object([String: AnyCodable])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let v = try? container.decode(String.self) { self = .string(v) }
        else if let v = try? container.decode(Int.self) { self = .int(v) }
        else if let v = try? container.decode(Double.self) { self = .double(v) }
        else if let v = try? container.decode(Bool.self) { self = .bool(v) }
        else if let v = try? container.decode([AnyCodable].self) { self = .array(v) }
        else if let v = try? container.decode([String: AnyCodable].self) { self = .object(v) }
        else { self = .null }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .array(let v): try container.encode(v)
        case .object(let v): try container.encode(v)
        case .null: try container.encodeNil()
        }
    }
}
