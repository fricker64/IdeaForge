import Foundation
import SwiftData

@Observable
final class PipelineViewModel {
    var isRunningStage = false
    var errorMessage: String?
    var expandedPromptStageId: UUID?   // which stage has the prompt editor open
    var expandedOutputStageId: UUID?   // which completed stage has output expanded

    // MARK: - Start a fresh pipeline

    @MainActor
    func startPipeline(for idea: Idea, provider: AIProvider, context: ModelContext) async {
        guard idea.pipeline == nil else { return }
        isRunningStage = true
        errorMessage = nil

        let stages = PipelineService.shared.makeStages(for: idea)
        let run = PipelineRun()
        stages.forEach {
            context.insert($0)
            run.stages.append($0)
        }
        context.insert(run)
        idea.pipeline = run
        try? context.save()

        await runCurrentStage(run: run, provider: provider, context: context)
    }

    // MARK: - Run whichever stage is current

    @MainActor
    func runCurrentStage(run: PipelineRun, provider: AIProvider, context: ModelContext) async {
        guard let stage = run.currentStage, stage.status == "pending" || stage.status == "running" else {
            isRunningStage = false
            return
        }
        isRunningStage = true
        errorMessage = nil
        defer { isRunningStage = false }

        do {
            try await PipelineService.shared.runStage(stage, provider: provider)
            try? context.save()
        } catch {
            stage.status = "pending"
            errorMessage = error.localizedDescription
            try? context.save()
        }
    }

    // MARK: - User picks a branch choice

    @MainActor
    func pickChoice(choiceId: String, stage: PipelineStage, run: PipelineRun, idea: Idea, provider: AIProvider, context: ModelContext) async {
        PipelineService.shared.pickChoice(choiceId: choiceId, stage: stage, run: run, idea: idea, context: context)
        // Auto-run the next stage
        await runCurrentStage(run: run, provider: provider, context: context)
    }

    // MARK: - Re-run a stage (clears downstream)

    @MainActor
    func rerunStage(_ stage: PipelineStage, run: PipelineRun, provider: AIProvider, context: ModelContext) async {
        PipelineService.shared.rerunStage(stage, run: run, context: context)
        await runCurrentStage(run: run, provider: provider, context: context)
    }

    // MARK: - Save final output as IdeaPlan

    @MainActor
    func saveFinalPlan(run: PipelineRun, idea: Idea, context: ModelContext) {
        do {
            try PipelineService.shared.saveFinalPlan(run: run, idea: idea, context: context)
        } catch {
            errorMessage = "Failed to save plan: \(error.localizedDescription)"
        }
    }

    // MARK: - Reset entire pipeline

    @MainActor
    func resetPipeline(for idea: Idea, context: ModelContext) {
        if let run = idea.pipeline {
            context.delete(run)
            idea.pipeline = nil
            try? context.save()
        }
    }

    func togglePromptEditor(for stageId: UUID) {
        expandedPromptStageId = expandedPromptStageId == stageId ? nil : stageId
    }

    func toggleOutputExpanded(for stageId: UUID) {
        expandedOutputStageId = expandedOutputStageId == stageId ? nil : stageId
    }
}
