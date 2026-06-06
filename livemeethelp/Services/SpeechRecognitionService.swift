import Foundation
import Speech
import CoreMedia

// Wraps SFSpeechRecognizer and bridges it to the CMSampleBuffer async stream
// coming from AudioCaptureService.  onTranscript is called on a background
// thread — callers must hop to MainActor themselves.

final class SpeechRecognitionService {

    var onTranscript: ((String, Bool) -> Void)?

    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var feedTask: Task<Void, Never>?

    private(set) var isRunning = false

    init() {
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }

    // MARK: - Start

    func start(audioStream: AsyncStream<CMSampleBuffer>) async throws {
        guard await requestSpeechAuthorization() else { throw SpeechError.permissionDenied }
        guard let recognizer, recognizer.isAvailable else { throw SpeechError.recognizerUnavailable }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        recognitionRequest = request

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                self.onTranscript?(result.bestTranscription.formattedString, result.isFinal)
            }
            if error != nil || result?.isFinal == true {
                self.recognitionRequest = nil
                self.recognitionTask    = nil
            }
        }

        isRunning = true
        feedTask = Task.detached(priority: .userInitiated) { [weak self] in
            for await buffer in audioStream {
                self?.recognitionRequest?.appendAudioSampleBuffer(buffer)
            }
        }
    }

    // MARK: - Stop

    func stop() {
        feedTask?.cancel()
        feedTask = nil
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask    = nil
        isRunning = false
    }

    // MARK: - Permission

    private func requestSpeechAuthorization() async -> Bool {
        await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0 == .authorized) }
        }
    }
}

// MARK: - Errors

enum SpeechError: LocalizedError {
    case permissionDenied, recognizerUnavailable
    var errorDescription: String? {
        switch self {
        case .permissionDenied:      return "Speech recognition permission was denied."
        case .recognizerUnavailable: return "Speech recognizer is not available right now."
        }
    }
}
