import SwiftUI
import SwiftData

@main
struct IdeaForgeApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Idea.self, IdeaPlan.self, IdeaNote.self, PromptTemplate.self)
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
        let context = container.mainContext
        let descriptor = FetchDescriptor<PromptTemplate>()
        let existing = (try? context.fetch(descriptor)) ?? []
        guard existing.isEmpty else { return }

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
    }
}

private struct TemplateJSON: Decodable {
    let name: String
    let isDefault: Bool
    let userPromptPrefix: String
    let systemPrompt: String
}
