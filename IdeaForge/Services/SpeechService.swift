import Foundation
import AVFoundation
import Speech

enum SpeechServiceError: Error, LocalizedError {
    case permissionDenied
    case noTranscript
    case recordingFailed(Error)
    case transcriptionFailed(Error)

    var errorDescription: String? {
        switch self {
        case .permissionDenied: return "Microphone or speech recognition permission denied."
        case .noTranscript: return "No speech detected in the recording."
        case .recordingFailed(let e): return "Recording failed: \(e.localizedDescription)"
        case .transcriptionFailed(let e): return "Transcription failed: \(e.localizedDescription)"
        }
    }
}

@Observable
final class SpeechService: NSObject {
    private var audioRecorder: AVAudioRecorder?
    private(set) var isRecording = false
    private(set) var currentRecordingURL: URL?

    // MARK: - Permissions

    func requestPermissions() async -> Bool {
        let micGranted = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard micGranted else { return false }

        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        return speechStatus == .authorized
    }

    // MARK: - Recording

    func startRecording() throws -> URL {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: .defaultToSpeaker)
        try session.setActive(true)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        audioRecorder = try AVAudioRecorder(url: url, settings: settings)
        audioRecorder?.isMeteringEnabled = true
        audioRecorder?.record()
        isRecording = true
        currentRecordingURL = url
        return url
    }

    func stopRecording() -> URL? {
        audioRecorder?.stop()
        isRecording = false
        let url = currentRecordingURL
        currentRecordingURL = nil
        try? AVAudioSession.sharedInstance().setActive(false)
        return url
    }

    // MARK: - Transcription

    func transcribe(url: URL) async throws -> String {
        guard let recognizer = SFSpeechRecognizer(locale: Locale.current),
              recognizer.isAvailable else {
            throw SpeechServiceError.permissionDenied
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false

        return try await withCheckedThrowingContinuation { continuation in
            recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    continuation.resume(throwing: SpeechServiceError.transcriptionFailed(error))
                    return
                }
                guard let result, result.isFinal else { return }
                let text = result.bestTranscription.formattedString
                if text.isEmpty {
                    continuation.resume(throwing: SpeechServiceError.noTranscript)
                } else {
                    continuation.resume(returning: text)
                }
            }
        }
    }

    // MARK: - Metering (for waveform animation)

    func averagePower() -> Float {
        audioRecorder?.updateMeters()
        return audioRecorder?.averagePower(forChannel: 0) ?? -160
    }
}
