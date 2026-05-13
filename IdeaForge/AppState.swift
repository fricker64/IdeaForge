import Foundation

/// Shared navigation state for cross-tab flows (e.g. Capture → Pipeline).
@Observable
final class AppState {
    var selectedTab: Int = 1          // 0=Ideas, 1=Capture, 2=Settings
    var pipelineTarget: Idea? = nil   // set to push straight into pipeline
    var pipelineProvider: AIProvider = .openAI
}
