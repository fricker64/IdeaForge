import SwiftUI
import SwiftData

@main
struct IdeaForgeApp: App {
    let container: ModelContainer
    private let currentTemplateVersion = 2
    @AppStorage("promptTemplateVersion") private var templateVersion = 0
    @AppStorage("pipelineStageMigrationDone") private var pipelineMigrationDone = false

    init() {
        do {
            container = try ModelContainer(for: Idea.self, IdeaPlan.self, IdeaNote.self, PromptTemplate.self, PipelineRun.self, PipelineStage.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    @State private var themeManager = ThemeManager.shared

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(themeManager)
                .task { await setup() }
        }
        .modelContainer(container)
    }

    @MainActor
    private func setup() async {
        await NotificationService.shared.requestPermission()
        NotificationService.shared.scheduleDailyReview()
        await seedTemplatesIfNeeded()
        migrateStuckPipelineStages()
    }

    // MARK: - Template seeding

    @MainActor
    private func seedTemplatesIfNeeded() async {
        guard templateVersion < currentTemplateVersion else { return }
        let context = container.mainContext
        let existing = (try? context.fetch(FetchDescriptor<PromptTemplate>())) ?? []
        existing.forEach { context.delete($0) }
        guard let url = Bundle.main.url(forResource: "PromptTemplates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let templates = try? JSONDecoder().decode([TemplateJSON].self, from: data) else { return }
        for t in templates {
            context.insert(PromptTemplate(name: t.name, systemPrompt: t.systemPrompt,
                                          userPromptPrefix: t.userPromptPrefix, isDefault: t.isDefault))
        }
        try? context.save()
        templateVersion = currentTemplateVersion
    }

    // MARK: - One-off pipeline migration

    /// Resets any stage stuck in "running" or in "awaitingChoice" with output
    /// that the updated decoders can't parse. Downstream stages are cleared so
    /// the run resumes cleanly from the earliest broken point.
    @MainActor
    private func migrateStuckPipelineStages() {
        guard !pipelineMigrationDone else { return }
        defer { pipelineMigrationDone = true }

        let context = container.mainContext
        let stages = (try? context.fetch(FetchDescriptor<PipelineStage>())) ?? []
        let runs   = (try? context.fetch(FetchDescriptor<PipelineRun>()))   ?? []

        for stage in stages {
            let isStuck: Bool
            switch stage.status {
            case "running":        isStuck = true
            case "awaitingChoice": isStuck = !canParse(stage: stage)
            default:               isStuck = false
            }
            guard isStuck else { continue }

            guard let run = runs.first(where: { $0.stages.contains { $0.id == stage.id } }) else { continue }

            for downstream in run.sortedStages where downstream.index >= stage.index {
                downstream.rawOutput        = ""
                downstream.selectedChoiceId = nil
                downstream.status           = "pending"
                // Preserve stage 0's prompt/input since it was hardcoded at creation
                if downstream.index > 0 {
                    downstream.systemPrompt = ""
                    downstream.userInput    = ""
                }
            }
            run.currentStageIndex = stage.index
            run.status = "running"
        }

        try? context.save()
    }

    private func canParse(stage: PipelineStage) -> Bool {
        guard !stage.rawOutput.isEmpty, let data = stage.rawOutput.data(using: .utf8) else { return false }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        switch stage.stageType {
        case "clarifier":        return (try? decoder.decode(ClarifierResponse.self,  from: data)) != nil
        case "scopeDefiner":     return (try? decoder.decode(ScopeResponse.self,      from: data)) != nil
        case "approachSelector": return (try? decoder.decode(ApproachResponse.self,   from: data)) != nil
        default:                 return true
        }
    }
}

// MARK: - Private helpers

private struct TemplateJSON: Decodable {
    let name: String
    let isDefault: Bool
    let userPromptPrefix: String
    let systemPrompt: String
}
