import Foundation

// MARK: - Protocol

protocol AIServiceProtocol {
    func sendMessage(_ messages: [Message]) async throws -> String
}

// MARK: - Factory

// Returns the right service implementation for the currently selected provider.
struct AIServiceFactory {
    static func create(settings: AppSettings) -> AIServiceProtocol {
        switch settings.selectedProvider {
        case .openAI:
            return OpenAIService(apiKey: settings.openAIKey, model: settings.openAIModel)
        case .gemini:
            return GeminiService(apiKey: settings.geminiKey, model: settings.geminiModel)
        case .claude:
            return ClaudeService(apiKey: settings.claudeKey, model: settings.claudeModel)
        case .ollama:
            return OllamaService(baseURL: settings.ollamaURL, model: settings.ollamaModel)
        }
    }
}

// MARK: - OpenAI (ChatGPT)

struct OpenAIService: AIServiceProtocol {
    let apiKey: String
    let model:  String

    func sendMessage(_ messages: [Message]) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingAPIKey("OpenAI") }

        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)",    forHTTPHeaderField: "Authorization")
        req.setValue("application/json",    forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model":       model,
            "messages":    messages.map { ["role": $0.role.rawValue, "content": $0.content] },
            "max_tokens":  1024,
            "temperature": 0.7
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        try validateHTTPResponse(response, data: data, provider: "OpenAI")

        let decoded = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        return decoded.choices.first?.message.content ?? ""
    }
}

private struct OpenAIResponse: Decodable {
    struct Choice: Decodable {
        struct Msg: Decodable { let content: String }
        let message: Msg
    }
    let choices: [Choice]
}

// MARK: - Google Gemini

struct GeminiService: AIServiceProtocol {
    let apiKey: String
    let model:  String

    func sendMessage(_ messages: [Message]) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingAPIKey("Gemini") }

        let urlStr = "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)"
        guard let url = URL(string: urlStr) else { throw AIError.invalidResponse }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let systemMessages = messages.filter { $0.role == .system }
        let chatMessages   = messages.filter { $0.role != .system }

        var body: [String: Any] = [
            "contents": chatMessages.map { msg in
                ["role":  msg.role == .assistant ? "model" : "user",
                 "parts": [["text": msg.content]]]
            }
        ]
        if let sys = systemMessages.first {
            body["systemInstruction"] = ["parts": [["text": sys.content]]]
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        try validateHTTPResponse(response, data: data, provider: "Gemini")

        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
        return decoded.candidates.first?.content.parts.first?.text ?? ""
    }
}

private struct GeminiResponse: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable { let text: String }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]
}

// MARK: - Anthropic Claude

struct ClaudeService: AIServiceProtocol {
    let apiKey: String
    let model:  String

    func sendMessage(_ messages: [Message]) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingAPIKey("Claude") }

        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(apiKey,             forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01",       forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let systemContent = messages.filter { $0.role == .system }
                                     .map { $0.content }
                                     .joined(separator: "\n")
        let chatMessages  = messages.filter { $0.role != .system }

        var body: [String: Any] = [
            "model":      model,
            "max_tokens": 1024,
            "messages":   chatMessages.map { ["role": $0.role.rawValue, "content": $0.content] }
        ]
        if !systemContent.isEmpty { body["system"] = systemContent }

        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        try validateHTTPResponse(response, data: data, provider: "Claude")

        let decoded = try JSONDecoder().decode(ClaudeResponse.self, from: data)
        return decoded.content.first?.text ?? ""
    }
}

private struct ClaudeResponse: Decodable {
    struct Block: Decodable { let text: String }
    let content: [Block]
}

// MARK: - Ollama (Local)

struct OllamaService: AIServiceProtocol {
    let baseURL: String
    let model:   String

    func sendMessage(_ messages: [Message]) async throws -> String {
        let trimmed  = baseURL.trimmingCharacters(in: .init(charactersIn: "/"))
        guard let url = URL(string: "\(trimmed)/api/chat") else {
            throw AIError.apiError("Invalid Ollama URL: \(baseURL)")
        }

        var req = URLRequest(url: url)
        req.httpMethod       = "POST"
        req.timeoutInterval  = 120
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model":    model,
            "messages": messages.map { ["role": $0.role.rawValue, "content": $0.content] },
            "stream":   false
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: req)
        let decoded   = try JSONDecoder().decode(OllamaResponse.self, from: data)
        return decoded.message.content
    }
}

private struct OllamaResponse: Decodable {
    struct OMsg: Decodable { let content: String }
    let message: OMsg
}

// MARK: - Shared HTTP Validation

private func validateHTTPResponse(_ response: URLResponse, data: Data, provider: String) throws {
    guard let http = response as? HTTPURLResponse else { throw AIError.invalidResponse }
    switch http.statusCode {
    case 200...299: return
    case 401:       throw AIError.invalidAPIKey(provider)
    default:
        let body = String(data: data, encoding: .utf8) ?? "no body"
        throw AIError.apiError("\(provider) \(http.statusCode): \(body)")
    }
}

// MARK: - Errors

enum AIError: LocalizedError {
    case missingAPIKey(String)
    case invalidAPIKey(String)
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let p):  return "Enter your \(p) API key in Settings."
        case .invalidAPIKey(let p):  return "Invalid \(p) API key — check Settings."
        case .invalidResponse:       return "Unexpected response from AI service."
        case .apiError(let msg):     return msg
        }
    }
}
