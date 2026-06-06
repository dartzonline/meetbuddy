import Foundation
import SwiftUI

@Observable
@MainActor
final class AppState {

    // MARK: - UI State

    var transcriptEntries: [TranscriptEntry] = []
    var messages: [Message] = []
    var isCapturing = false
    var isProcessingAI = false
    var inputText = ""
    var showSettings = false
    var errorMessage: String? = nil

    // QoL state
    var isCompactMode = false       // collapsed to a slim bar
    var isClickThrough = false      // overlay passes mouse events to apps below
    var lastCopiedText: String? = nil

    // MARK: - Settings

    var settings = AppSettings()

    // MARK: - Services

    let audioCapture  = AudioCaptureService()
    let speechService = SpeechRecognitionService()

    // MARK: - Init

    init() {
        loadSettings()
        speechService.onTranscript = { [weak self] text, isFinal in
            Task { @MainActor [weak self] in
                self?.applyTranscript(text: text, isFinal: isFinal)
            }
        }
    }

    // MARK: - Transcript

    private func applyTranscript(text: String, isFinal: Bool) {
        if isFinal {
            if let idx = transcriptEntries.indices.last, !transcriptEntries[idx].isFinal {
                transcriptEntries[idx] = TranscriptEntry(text: text, timestamp: Date(), isFinal: true)
            } else {
                transcriptEntries.append(TranscriptEntry(text: text, timestamp: Date(), isFinal: true))
            }
            if transcriptEntries.count > 120 {
                transcriptEntries.removeFirst(transcriptEntries.count - 120)
            }
        } else {
            if let idx = transcriptEntries.indices.last, !transcriptEntries[idx].isFinal {
                transcriptEntries[idx] = TranscriptEntry(text: text, timestamp: Date(), isFinal: false)
            } else {
                transcriptEntries.append(TranscriptEntry(text: text, timestamp: Date(), isFinal: false))
            }
        }
    }

    // MARK: - Capture

    func startCapture() async {
        do {
            try await audioCapture.start()
            guard let stream = audioCapture.audioBufferStream else { return }
            try await speechService.start(audioStream: stream)
            isCapturing = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopCapture() {
        audioCapture.stop()
        speechService.stop()
        isCapturing = false
    }

    // MARK: - AI Chat

    func sendMessage() async {
        let question = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isProcessingAI else { return }
        inputText = ""

        let transcriptContext = transcriptEntries
            .filter(\.isFinal)
            .suffix(40)
            .map(\.text)
            .joined(separator: " ")

        messages.append(Message(role: .user, content: question))
        isProcessingAI = true

        let systemPrompt = settings.systemPrompt.isEmpty
            ? "You are an AI meeting assistant with access to a live transcript. Be concise, accurate, and practical."
            : settings.systemPrompt

        let contextualContent = transcriptContext.isEmpty
            ? question
            : "Live meeting transcript:\n\(transcriptContext)\n\nUser question: \(question)"

        var apiMessages = [Message(role: .system, content: systemPrompt)]
        apiMessages += messages.dropLast()
        apiMessages.append(Message(role: .user, content: contextualContent))

        do {
            let service = AIServiceFactory.create(settings: settings)
            let response = try await service.sendMessage(apiMessages)
            messages.append(Message(role: .assistant, content: response))
        } catch {
            messages.append(Message(role: .assistant, content: "⚠ \(error.localizedDescription)"))
        }

        isProcessingAI = false
    }

    // Paste clipboard content as a question
    func askFromClipboard() {
        guard let text = NSPasteboard.general.string(forType: .string),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        inputText = text
    }

    func clearConversation() {
        messages.removeAll()
        transcriptEntries.removeAll()
    }

    // MARK: - Persistence

    func loadSettings() {
        guard let data = UserDefaults.standard.data(forKey: "AppSettings"),
              let decoded = try? JSONDecoder().decode(AppSettings.self, from: data)
        else { return }
        settings = decoded
    }

    func saveSettings() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        UserDefaults.standard.set(data, forKey: "AppSettings")
    }
}
