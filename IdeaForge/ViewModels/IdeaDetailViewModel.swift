import Foundation
import SwiftData

@Observable
final class IdeaDetailViewModel {
    var newNoteText = ""
    var isRegenerating = false
    var errorMessage: String?

    func addNote(to idea: Idea, context: ModelContext) {
        let trimmed = newNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let note = IdeaNote(text: trimmed)
        idea.notes.append(note)
        idea.updatedAt = Date()
        newNoteText = ""
        try? context.save()
    }

    @MainActor
    func regeneratePlan(
        for idea: Idea,
        template: PromptTemplate,
        provider: AIProvider,
        context: ModelContext
    ) async {
        isRegenerating = true
        errorMessage = nil
        defer { isRegenerating = false }

        let fullPrompt = template.userPromptPrefix + idea.rawText

        do {
            let planResponse: PlanResponse
            switch provider {
            case .openAI:
                planResponse = try await OpenAIService.shared.generatePlan(
                    idea: fullPrompt,
                    systemPrompt: template.systemPrompt
                )
            case .claude:
                planResponse = try await ClaudeService.shared.generatePlan(
                    idea: fullPrompt,
                    systemPrompt: template.systemPrompt
                )
            }

            let plan = IdeaPlan(
                rawJSON: fullPrompt,
                totalDays: planResponse.totalDays,
                lastUpdatedHours: idea.hoursPerDay,
                milestones: planResponse.toMilestones(),
                dailyPlanData: planResponse.toDailyPlanData()
            )
            context.insert(plan)
            idea.plan = plan
            idea.updatedAt = Date()
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
