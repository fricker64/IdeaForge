import Foundation

final class ClaudeService {
    static let shared = ClaudeService()
    private init() {}

    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let model = "claude-sonnet-4-6"
    private let maxTokens = 4096

    // Generic call — returns raw JSON string. Used by PipelineService.
    func call(systemPrompt: String, userInput: String) async throws -> String {
        guard let apiKey = KeychainHelper.load(for: KeychainHelper.claudeKey), !apiKey.isEmpty else {
            throw AIServiceError.missingAPIKey
        }
        let body = ClaudeRequest(
            model: model,
            maxTokens: maxTokens,
            system: systemPrompt + "\n\nRespond ONLY with valid JSON.",
            messages: [ClaudeMessage(role: "user", content: userInput)]
        )
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            throw AIServiceError.httpError(httpResponse.statusCode)
        }
        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)
        guard let text = claudeResponse.content.first(where: { $0.type == "text" })?.text else {
            throw AIServiceError.invalidResponse
        }
        return text
    }

    func generatePlan(idea: String, systemPrompt: String) async throws -> PlanResponse {
        guard let apiKey = KeychainHelper.load(for: KeychainHelper.claudeKey), !apiKey.isEmpty else {
            throw AIServiceError.missingAPIKey
        }

        let body = ClaudeRequest(
            model: model,
            maxTokens: maxTokens,
            system: systemPrompt + "\n\nRespond ONLY with valid JSON matching the schema exactly.",
            messages: [ClaudeMessage(role: "user", content: idea)]
        )

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            throw AIServiceError.httpError(httpResponse.statusCode)
        }

        let claudeResponse: ClaudeResponse
        do {
            claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)
        } catch {
            throw AIServiceError.decodingFailed(error)
        }

        guard let text = claudeResponse.content.first(where: { $0.type == "text" })?.text,
              let jsonData = text.data(using: .utf8) else {
            throw AIServiceError.invalidResponse
        }

        do {
            return try JSONDecoder().decode(PlanResponse.self, from: jsonData)
        } catch {
            throw AIServiceError.jsonParsingFailed
        }
    }
}
