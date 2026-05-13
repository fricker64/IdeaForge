import Foundation
import SwiftData

enum AIProvider: String, CaseIterable {
    case openAI = "OpenAI (GPT-4o)"
    case claude = "Claude"
}

@Observable
final class CaptureViewModel {
    var ideaText = ""
    var isRecording = false
    var isTranscribing = false
    var isGenerating = false
    var errorMessage: String?
    var recordingURL: URL?

    private let speechService = SpeechService()

    var hasPermissions = false

    func requestPermissions() async {
        hasPermissions = await speechService.requestPermissions()
    }

    func startRecording() {
        do {
            recordingURL = try speechService.startRecording()
            isRecording = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopAndTranscribe() async {
        guard let url = speechService.stopRecording() else {
            isRecording = false
            return
        }
        isRecording = false
        isTranscribing = true
        defer { isTranscribing = false }

        do {
            let transcript = try await speechService.transcribe(url: url)
            if ideaText.isEmpty {
                ideaText = transcript
            } else {
                ideaText += " " + transcript
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func averagePower() -> Float {
        speechService.averagePower()
    }

    @MainActor
    @discardableResult
    func saveIdea(context: ModelContext, existingIdea: Idea? = nil) -> Idea? {
        let trimmed = ideaText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Please enter or record an idea first."
            return nil
        }
        if let existing = existingIdea {
            existing.rawText += "\n\n" + trimmed
            existing.updatedAt = Date()
            try? context.save()
            ideaText = ""
            errorMessage = nil
            return existing
        } else {
            let title = String(trimmed.prefix(60)).components(separatedBy: .newlines).first ?? trimmed
            let idea = Idea(title: title, rawText: trimmed)
            context.insert(idea)
            try? context.save()
            ideaText = ""
            errorMessage = nil
            return idea
        }
    }

    @MainActor
    func generatePlan(
        template: PromptTemplate,
        provider: AIProvider,
        context: ModelContext,
        existingIdea: Idea? = nil
    ) async {
        let trimmed = ideaText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Please enter or record an idea first."
            return
        }
        isGenerating = true
        errorMessage = nil
        defer { isGenerating = false }

        let fullPrompt = template.userPromptPrefix + trimmed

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
                lastUpdatedHours: 2.0,
                milestones: planResponse.toMilestones(),
                dailyPlanData: planResponse.toDailyPlanData()
            )

            if let existing = existingIdea {
                existing.plan = plan
                existing.updatedAt = Date()
            } else {
                let idea = Idea(title: planResponse.title, rawText: trimmed)
                idea.plan = plan
                context.insert(idea)
            }
            try context.save()
            ideaText = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
