import Foundation
import SwiftData

@Observable
final class IdeasViewModel {
    var searchText = ""

    func filteredIdeas(_ ideas: [Idea]) -> [Idea] {
        let sorted = ideas.sorted {
            if $0.isPriority != $1.isPriority { return $0.isPriority }
            return $0.updatedAt > $1.updatedAt
        }
        guard !searchText.isEmpty else { return sorted }
        return sorted.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.rawText.localizedCaseInsensitiveContains(searchText)
        }
    }

    func togglePriority(_ idea: Idea) {
        idea.isPriority.toggle()
        idea.updatedAt = Date()
        if idea.isPriority {
            NotificationService.shared.schedulePriorityReminder(for: idea)
        } else {
            NotificationService.shared.cancelPriorityReminder(for: idea)
        }
    }

    func deleteIdea(_ idea: Idea, context: ModelContext) {
        NotificationService.shared.cancelPriorityReminder(for: idea)
        context.delete(idea)
    }
}
