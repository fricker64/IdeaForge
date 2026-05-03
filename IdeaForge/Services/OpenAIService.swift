import Foundation

enum AIServiceError: Error, LocalizedError {
    case missingAPIKey
    case invalidResponse
    case httpError(Int)
    case decodingFailed(Error)
    case jsonParsingFailed

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "No API key configured. Add one in Settings."
        case .invalidResponse: return "Invalid response from AI service."
        case .httpError(let code): return "HTTP error \(code) from AI service."
        case .decodingFailed(let e): return "Failed to decode response: \(e.localizedDescription)"
        case .jsonParsingFailed: return "AI returned malformed JSON for the plan."
        }
    }
}

final class OpenAIService {
    static let shared = OpenAIService()
    private init() {}

    private let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!
    private let model = "gpt-4o"

    // Generic call — returns raw JSON string. Used by PipelineService.
    func call(systemPrompt: String, userInput: String) async throws -> String {
        guard let apiKey = KeychainHelper.load(for: KeychainHelper.openAIKey), !apiKey.isEmpty else {
            throw AIServiceError.missingAPIKey
        }
        // OpenAI requires the word "json" in the prompt when using json_object response format
        let body = OpenAIChatRequest(
            model: model,
            messages: [
                OpenAIMessage(role: "system", content: systemPrompt + "\n\nRespond ONLY with valid JSON."),
                OpenAIMessage(role: "user", content: userInput)
            ],
            responseFormat: ResponseFormat(type: "json_object")
        )
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            throw AIServiceError.httpError(httpResponse.statusCode)
        }
        let chatResponse = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        guard let content = chatResponse.choices.first?.message.content else {
            throw AIServiceError.invalidResponse
        }
        return content
    }

    func generatePlan(idea: String, systemPrompt: String) async throws -> PlanResponse {
        guard let apiKey = KeychainHelper.load(for: KeychainHelper.openAIKey), !apiKey.isEmpty else {
            throw AIServiceError.missingAPIKey
        }

        let body = OpenAIChatRequest(
            model: model,
            messages: [
                OpenAIMessage(role: "system", content: systemPrompt),
                OpenAIMessage(role: "user", content: idea)
            ],
            responseFormat: ResponseFormat(type: "json_object")
        )

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            throw AIServiceError.httpError(httpResponse.statusCode)
        }

        let chatResponse: OpenAIChatResponse
        do {
            chatResponse = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        } catch {
            throw AIServiceError.decodingFailed(error)
        }

        guard let content = chatResponse.choices.first?.message.content,
              let jsonData = content.data(using: .utf8) else {
            throw AIServiceError.invalidResponse
        }

        do {
            return try JSONDecoder().decode(PlanResponse.self, from: jsonData)
        } catch {
            throw AIServiceError.jsonParsingFailed
        }
    }
}
