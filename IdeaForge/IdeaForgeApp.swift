import SwiftUI
import SwiftData

@main
struct IdeaForgeApp: App {
    let container: ModelContainer
    // Bump this whenever PromptTemplates.json changes — triggers automatic re-seed on next launch
    private let currentTemplateVersion = 2
    @AppStorage("promptTemplateVersion") private var templateVersion = 0

    init() {
        do {
            container = try ModelContainer(for: Idea.self, IdeaPlan.self, IdeaNote.self, PromptTemplate.self, PipelineRun.self, PipelineStage.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .task { await setup() }
        }
        .modelContainer(container)
    }

    @MainActor
    private func setup() async {
        await NotificationService.shared.requestPermission()
        NotificationService.shared.scheduleDailyReview()
        await seedTemplatesIfNeeded()
    }

    @MainActor
    private func seedTemplatesIfNeeded() async {
        guard templateVersion < currentTemplateVersion else { return }

        let context = container.mainContext

        // Remove stale templates before re-seeding
        let existing = (try? context.fetch(FetchDescriptor<PromptTemplate>())) ?? []
        existing.forEach { context.delete($0) }

        guard let url = Bundle.main.url(forResource: "PromptTemplates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let templates = try? JSONDecoder().decode([TemplateJSON].self, from: data) else {
            return
        }

        for t in templates {
            let template = PromptTemplate(
                name: t.name,
                systemPrompt: t.systemPrompt,
                userPromptPrefix: t.userPromptPrefix,
                isDefault: t.isDefault
            )
            context.insert(template)
        }
        try? context.save()
        templateVersion = currentTemplateVersion
    }
}

private struct TemplateJSON: Decodable {
    let name: String
    let isDefault: Bool
    let userPromptPrefix: String
    let systemPrompt: String
}
