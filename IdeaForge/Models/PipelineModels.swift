import Foundation
import SwiftData

// MARK: - SwiftData Models

@Model
final class PipelineRun {
    var id: UUID
    var startedAt: Date
    var status: String          // "running" | "paused" | "complete"
    var currentStageIndex: Int
    @Relationship(deleteRule: .cascade) var stages: [PipelineStage]

    init() {
        self.id = UUID()
        self.startedAt = Date()
        self.status = "running"
        self.currentStageIndex = 0
        self.stages = []
    }

    var sortedStages: [PipelineStage] {
        stages.sorted { $0.index < $1.index }
    }

    var currentStage: PipelineStage? {
        sortedStages.first { $0.index == currentStageIndex }
    }

    var isComplete: Bool { status == "complete" }
}

@Model
final class PipelineStage {
    var id: UUID
    var index: Int
    var stageType: String       // "clarifier" | "scopeDefiner" | "approachSelector" | "taskOrchestrator"
    var stageTitle: String
    var systemPrompt: String    // editable before firing
    var userInput: String       // built from accumulated context
    var rawOutput: String       // raw JSON from GPT
    var selectedChoiceId: String?
    var status: String          // "pending" | "running" | "awaitingChoice" | "complete" | "skipped"
    var createdAt: Date

    init(index: Int, stageType: String, stageTitle: String, systemPrompt: String, userInput: String) {
        self.id = UUID()
        self.index = index
        self.stageType = stageType
        self.stageTitle = stageTitle
        self.systemPrompt = systemPrompt
        self.userInput = userInput
        self.rawOutput = ""
        self.selectedChoiceId = nil
        self.status = "pending"
        self.createdAt = Date()
    }
}

// MARK: - Stage 1: Clarifier Response

struct ClarifierResponse: Codable {
    let summary: String
    let coreInsight: String
    let directions: [ClarifierDirection]
    let risks: [String]
    let nextStagePrompt: String

    struct ClarifierDirection: Codable, Identifiable {
        let id: String
        let title: String
        let description: String
        let pros: [String]
        let cons: [String]
    }
}

// MARK: - Stage 2: Scope Definer Response

struct ScopeResponse: Codable {
    let chosenDirection: String
    let coreFeatures: [String]
    let niceToHave: [String]
    let outOfScope: [String]
    let successCriteria: [String]
    let scopeVariants: [ScopeVariant]
    let nextStagePrompt: String

    struct ScopeVariant: Codable, Identifiable {
        let id: String
        let label: String
        let description: String
    }
}

// MARK: - Stage 3: Approach Selector Response

struct ApproachResponse: Codable {
    let approaches: [Approach]
    let recommendation: String
    let nextStagePrompt: String

    struct Approach: Codable, Identifiable {
        let id: String
        let title: String
        let description: String
        let techStack: [String]
        let pros: [String]
        let cons: [String]
        let estimatedHours: Int

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id          = try c.decode(String.self, forKey: .id)
            title       = try c.decode(String.self, forKey: .title)
            description = try c.decode(String.self, forKey: .description)
            techStack   = (try? c.decode([String].self, forKey: .techStack)) ?? []
            pros        = (try? c.decode([String].self, forKey: .pros)) ?? []
            cons        = (try? c.decode([String].self, forKey: .cons)) ?? []
            // AI sometimes returns hours as Double or String
            if let v = try? c.decode(Int.self, forKey: .estimatedHours) {
                estimatedHours = v
            } else if let v = try? c.decode(Double.self, forKey: .estimatedHours) {
                estimatedHours = Int(v)
            } else if let s = try? c.decode(String.self, forKey: .estimatedHours), let v = Int(s) {
                estimatedHours = v
            } else {
                estimatedHours = 0
            }
        }
    }
}

// MARK: - Stage 4: Task Orchestrator reuses PlanResponse (already defined in PlanResponse.swift)
