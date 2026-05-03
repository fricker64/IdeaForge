import Foundation
import SwiftData

@Model
final class Idea {
    var id: UUID
    var title: String
    var rawText: String
    var audioFileURL: URL?
    var createdAt: Date
    var updatedAt: Date
    var isPriority: Bool
    var hoursPerDay: Double

    @Relationship(deleteRule: .cascade) var plan: IdeaPlan?
    @Relationship(deleteRule: .cascade) var pipeline: PipelineRun?
    @Relationship(deleteRule: .cascade) var notes: [IdeaNote]

    init(
        title: String,
        rawText: String,
        audioFileURL: URL? = nil,
        isPriority: Bool = false,
        hoursPerDay: Double = 2.0
    ) {
        self.id = UUID()
        self.title = title
        self.rawText = rawText
        self.audioFileURL = audioFileURL
        self.createdAt = Date()
        self.updatedAt = Date()
        self.isPriority = isPriority
        self.hoursPerDay = hoursPerDay
        self.notes = []
    }
}
