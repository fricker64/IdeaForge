import Foundation
import SwiftData

@Model
final class PromptTemplate {
    var name: String
    var systemPrompt: String
    var userPromptPrefix: String
    var isDefault: Bool

    init(name: String, systemPrompt: String, userPromptPrefix: String, isDefault: Bool = false) {
        self.name = name
        self.systemPrompt = systemPrompt
        self.userPromptPrefix = userPromptPrefix
        self.isDefault = isDefault
    }
}
