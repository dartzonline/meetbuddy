import Foundation
import ScreenCaptureKit
import CoreMedia

// Captures system audio via ScreenCaptureKit (no virtual audio driver needed).
// sharingType = .none on the panel means we capture what the MEETING plays,
// not our own overlay.  Requires Screen Recording permission.

final class AudioCaptureService: NSObject {

    nonisolated(unsafe) private var streamContinuation: AsyncStream<CMSampleBuffer>.Continuation?
    private var scStream: SCStream?

    private(set) var isRunning = false
    private(set) var audioBufferStream: AsyncStream<CMSampleBuffer>?

    // MARK: - Start

    func start() async throws {
        let (asyncStream, continuation) = AsyncStream<CMSampleBuffer>.makeStream()
        audioBufferStream  = asyncStream
        streamContinuation = continuation

        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let display = content.displays.first else {
            continuation.finish()
            throw AudioCaptureError.noDisplayFound
        }

        let filter = SCContentFilter(display: display, excludingWindows: [])

        let config = SCStreamConfiguration()
        config.capturesAudio               = true
        config.excludesCurrentProcessAudio = true  // don't capture our own TTS if any
        config.sampleRate                  = 16_000 // matches SFSpeechRecognizer
        config.channelCount                = 1
        // Minimal video — we only need audio
        config.minimumFrameInterval        = CMTime(value: 1, timescale: 1)
        config.width  = 2
        config.height = 2

        let stream = SCStream(filter: filter, configuration: config, delegate: nil)
        try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: .global(qos: .userInitiated))
        try await stream.startCapture()

        scStream  = stream
        isRunning = true
    }

    // MARK: - Stop

    func stop() {
        Task {
            try? await scStream?.stopCapture()
            scStream           = nil
            streamContinuation?.finish()
            streamContinuation = nil
            isRunning          = false
        }
    }
}

// MARK: - SCStreamOutput

extension AudioCaptureService: SCStreamOutput {
    nonisolated func stream(
        _ stream: SCStream,
        didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of type: SCStreamOutputType
    ) {
        guard type == .audio else { return }
        streamContinuation?.yield(sampleBuffer)
    }
}

// MARK: - Errors

enum AudioCaptureError: LocalizedError {
    case noDisplayFound
    var errorDescription: String? { "No display found — cannot start audio capture." }
}
