import AVFoundation
import Foundation

/// Records one voice memo into a temporary m4a. Permission copy never says Allow.
@MainActor
final class VoiceRecorderController: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var denied = false
    @Published var pendingFile: URL?
    @Published var failure: String?

    private var recorder: AVAudioRecorder?

    func toggle() async {
        #if DEBUG && targetEnvironment(simulator)
        guard ReviewLaunch.captureKey == nil else { return }
        #endif
        if isRecording {
            stop()
            return
        }
        let granted = await requestPermission()
        if !granted {
            denied = true
            failure = String(localized: "The microphone is off. Open Settings to record a voice note, or seat the day with a photo or a line.")
            return
        }
        denied = false
        do {
            try start()
        } catch {
            failure = String(localized: "The recording did not start. Try again.")
        }
    }

    func stop() {
        recorder?.stop()
        recorder = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func discard() {
        stop()
        if let pendingFile {
            try? FileManager.default.removeItem(at: pendingFile)
        }
        pendingFile = nil
    }

    private func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    private func start() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("shu-voice-\(UUID().uuidString).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]
        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.delegate = self
        recorder.prepareToRecord()
        guard recorder.record() else {
            throw PassMediaStore.MediaError.writeFailed
        }
        self.recorder = recorder
        pendingFile = url
        isRecording = true
        failure = nil
    }
}

extension VoiceRecorderController: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            self.isRecording = false
            if !flag {
                self.failure = String(localized: "The recording did not finish. Try again.")
                self.pendingFile = nil
            }
        }
    }
}
