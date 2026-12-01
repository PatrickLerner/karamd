import AVFoundation
import Speech

/// Live speech-to-text from the default microphone, on-device when the locale supports it.
@MainActor
final class Dictation {
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var onEnd: (@MainActor (String?) -> Void)?

    var isRunning: Bool { task != nil }

    static func authorize() async -> Bool {
        guard await speechAuthorization() == .authorized else { return false }
        return await AVCaptureDevice.requestAccess(for: .audio)
    }

    // TCC answers on a background queue; a main-actor closure would trap there.
    nonisolated private static func speechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { c in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0) }
        }
    }

    /// `onText` gets the whole transcript so far. `onEnd` fires once, with a message if it failed.
    func start(onText: @escaping @MainActor (String) -> Void, onEnd: @escaping @MainActor (String?) -> Void) {
        let locale = UserDefaults.standard.string(forKey: "dictationLocale").map(Locale.init(identifier:)) ?? .current
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            onEnd("Speech recognition is not available for \(locale.identifier)")
            return
        }
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.addsPunctuation = true
        req.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        Self.tap(engine.inputNode, into: req)
        engine.prepare()
        do { try engine.start() } catch {
            engine.inputNode.removeTap(onBus: 0)
            onEnd("Microphone failed: \(error.localizedDescription)")
            return
        }
        request = req
        self.onEnd = onEnd
        task = Self.recognize(
            recognizer, req,
            onText: { [weak self] t in if self?.isRunning == true { onText(t) } },
            onDone: { [weak self] msg in self?.finish(msg) })
    }

    /// Stop listening; the final result still arrives.
    func stop() {
        request?.endAudio()
        stopAudio()
    }

    /// Stop without any further callbacks.
    func cancel() {
        onEnd = nil
        task?.cancel()
        finish(nil)
    }

    private func finish(_ msg: String?) {
        guard task != nil else { return }
        stopAudio()
        task = nil
        request = nil
        let end = onEnd
        onEnd = nil
        end?(msg)
    }

    private func stopAudio() {
        guard engine.isRunning else { return }
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
    }

    // Nonisolated so the audio-thread and recognizer-queue closures carry no main-actor check.
    nonisolated private static func tap(_ node: AVAudioInputNode, into req: SFSpeechAudioBufferRecognitionRequest) {
        node.installTap(onBus: 0, bufferSize: 1024, format: node.outputFormat(forBus: 0)) { buf, _ in
            req.append(buf)
        }
    }

    nonisolated private static func recognize(
        _ recognizer: SFSpeechRecognizer, _ req: SFSpeechAudioBufferRecognitionRequest,
        onText: @escaping @MainActor (String) -> Void, onDone: @escaping @MainActor (String?) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: req) { result, error in
            let text = result?.bestTranscription.formattedString
            let done = (result?.isFinal ?? false) || error != nil
            let msg = error?.localizedDescription
            Task { @MainActor in
                if let text { onText(text) }
                if done { onDone(text == nil ? msg : nil) }
            }
        }
    }
}
