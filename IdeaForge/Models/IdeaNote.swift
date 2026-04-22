import Foundation
import SwiftData

@Model
final class IdeaNote {
    var text: String
    var createdAt: Date

    init(text: String) {
        self.text = text
        self.createdAt = Date()
    }
}
