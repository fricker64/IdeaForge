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

// MARK: - Decoding helpers

/// Decodes a string that the AI might return as a plain string or an integer.
private func flexString(_ c: KeyedDecodingContainer<some CodingKey>, _ key: some CodingKey) -> String {
    if let s = try? c.decode(String.self, forKey: key) { return s }
    if let i = try? c.decode(Int.self,    forKey: key) { return String(i) }
    return ""
}

/// Decodes an id that might be String, Int, or missing — falls back to a stable UUID string.
private func flexId(_ c: KeyedDecodingContainer<some CodingKey>, _ key: some CodingKey) -> String {
    if let s = try? c.decode(String.self, forKey: key), !s.isEmpty { return s }
    if let i = try? c.decode(Int.self,    forKey: key) { return String(i) }
    return UUID().uuidString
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

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id          = flexId(c, CodingKeys.id)
            title       = flexString(c, CodingKeys.title)
            description = flexString(c, CodingKeys.description)
            pros        = (try? c.decode([String].self, forKey: .pros)) ?? []
            cons        = (try? c.decode([String].self, forKey: .cons)) ?? []
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        summary         = flexString(c, CodingKeys.summary)
        coreInsight     = (try? c.decode(String.self, forKey: .coreInsight)) ?? ""
        directions      = (try? c.decode([ClarifierDirection].self, forKey: .directions)) ?? []
        risks           = (try? c.decode([String].self, forKey: .risks)) ?? []
        nextStagePrompt = (try? c.decode(String.self, forKey: .nextStagePrompt)) ?? ""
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

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id          = flexId(c, CodingKeys.id)
            // AI sometimes uses "name" or "title" instead of "label"
            label       = (try? c.decode(String.self, forKey: .label))
                       ?? (try? c.decode(String.self, forKey: .id))
                       ?? flexString(c, CodingKeys.id)
            description = flexString(c, CodingKeys.description)
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        chosenDirection = flexString(c, CodingKeys.chosenDirection)
        coreFeatures    = (try? c.decode([String].self, forKey: .coreFeatures))    ?? []
        niceToHave      = (try? c.decode([String].self, forKey: .niceToHave))      ?? []
        outOfScope      = (try? c.decode([String].self, forKey: .outOfScope))      ?? []
        successCriteria = (try? c.decode([String].self, forKey: .successCriteria)) ?? []
        scopeVariants   = (try? c.decode([ScopeVariant].self, forKey: .scopeVariants)) ?? []
        nextStagePrompt = (try? c.decode(String.self, forKey: .nextStagePrompt))   ?? ""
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
            id          = flexId(c, CodingKeys.id)
            title       = flexString(c, CodingKeys.title)
            description = flexString(c, CodingKeys.description)
            techStack   = (try? c.decode([String].self, forKey: .techStack)) ?? []
            pros        = (try? c.decode([String].self, forKey: .pros))      ?? []
            cons        = (try? c.decode([String].self, forKey: .cons))      ?? []
            if let v = try? c.decode(Int.self,    forKey: .estimatedHours) { estimatedHours = v }
            else if let v = try? c.decode(Double.self, forKey: .estimatedHours) { estimatedHours = Int(v) }
            else if let s = try? c.decode(String.self, forKey: .estimatedHours), let v = Int(s) { estimatedHours = v }
            else { estimatedHours = 0 }
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        approaches      = (try? c.decode([Approach].self, forKey: .approaches))  ?? []
        recommendation  = flexString(c, CodingKeys.recommendation)
        nextStagePrompt = (try? c.decode(String.self, forKey: .nextStagePrompt)) ?? ""
    }
}

// MARK: - Stage 4: Task Orchestrator reuses PlanResponse (already defined in PlanResponse.swift)
