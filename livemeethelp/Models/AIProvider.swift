import Foundation

enum AIProviderType: String, CaseIterable, Codable, Identifiable {
    case openAI  = "ChatGPT (OpenAI)"
    case gemini  = "Gemini (Google)"
    case claude  = "Claude (Anthropic)"
    case ollama  = "Ollama (Local)"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .openAI:  return "brain.head.profile"
        case .gemini:  return "sparkles"
        case .claude:  return "waveform"
        case .ollama:  return "desktopcomputer"
        }
    }

    var defaultModels: [String] {
        switch self {
        case .openAI:  return ["gpt-4o", "gpt-4o-mini", "gpt-4-turbo", "gpt-3.5-turbo"]
        case .gemini:  return ["gemini-2.0-flash", "gemini-1.5-pro", "gemini-1.5-flash"]
        case .claude:  return ["claude-opus-4-5", "claude-sonnet-4-5", "claude-3-5-haiku-20241022"]
        case .ollama:  return ["llama3.2", "mistral", "codellama", "phi3"]
        }
    }
}

// Persisted to UserDefaults as JSON under "AppSettings"
struct AppSettings: Codable {
    var selectedProvider: AIProviderType = .openAI

    var openAIKey:    String = ""
    var openAIModel:  String = "gpt-4o"

    var geminiKey:    String = ""
    var geminiModel:  String = "gemini-2.0-flash"

    var claudeKey:    String = ""
    var claudeModel:  String = "claude-sonnet-4-5"

    var ollamaURL:    String = "http://localhost:11434"
    var ollamaModel:  String = "llama3.2"

    var systemPrompt: String = ""
    var autoCapture:  Bool   = false

    var fontSize:     Double = 13.0
    var panelOpacity: Double = 0.93
}
