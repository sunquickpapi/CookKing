import AVFoundation
import Observation
import Speech

/// Hands-Free mode: reads steps aloud, then listens for a command.
///
/// It never listens while speaking, so it can't hear its own voice. The
/// microphone is only on while Hands-Free is on and Cook Mode is showing.
@Observable
final class CookingVoice {
    private(set) var isOn = false
    private(set) var isListening = false
    private(set) var isSpeaking = false
    /// True when voice commands can't work, so the user should tap instead.
    private(set) var cannotListen = false
    /// True when the user hasn't allowed the microphone or speech recognition.
    var needsPermission = false

    /// Called on the main thread.
    @ObservationIgnored var onCommand: ((VoiceCommand) -> Void)?

    @ObservationIgnored private lazy var synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private lazy var speechDelegate = SpeechDelegate()
    @ObservationIgnored private lazy var engine = AVAudioEngine()
    @ObservationIgnored private lazy var recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var canListen = false
    @ObservationIgnored private var quickFailures = 0
    /// Goes up each time listening starts or stops, so late results are ignored.
    @ObservationIgnored private var session = 0

    // MARK: On and off

    func turnOn(reading text: String) {
        guard !isOn else { return }
        isOn = true
        quickFailures = 0
        cannotListen = false
        speechDelegate.onFinish = { [weak self] in
            self?.isSpeaking = false
            self?.startListening()
        }
        synthesizer.delegate = speechDelegate
        askPermission { [weak self] allowed in
            guard let self, self.isOn else { return }
            self.canListen = allowed
            self.needsPermission = !allowed
            self.cannotListen = !allowed
            self.startAudioSession()
            self.speak(text)
        }
    }

    func turnOff() {
        guard isOn else { return }
        isOn = false
        isSpeaking = false
        stopListening()
        speechDelegate.current = nil
        synthesizer.stopSpeaking(at: .immediate)
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers = []
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Reads `text`, then goes back to listening. Does nothing when off.
    func speak(_ text: String) {
        guard isOn else { return }
        stopListening()
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        speechDelegate.current = utterance
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    // MARK: Setup

    private func askPermission(then finish: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            guard status == .authorized else {
                DispatchQueue.main.async { finish(false) }
                return
            }
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async { finish(granted) }
            }
        }
    }

    private func startAudioSession() {
        let audio = AVAudioSession.sharedInstance()
        if canListen {
            try? audio.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .duckOthers])
        } else {
            try? audio.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
        try? audio.setActive(true)

        let center = NotificationCenter.default
        observers = [
            // A phone call or Siri needs the audio, so step aside.
            center.addObserver(forName: AVAudioSession.interruptionNotification,
                               object: nil, queue: .main) { [weak self] _ in
                self?.turnOff()
            },
            // Headphones were connected or removed.
            center.addObserver(forName: .AVAudioEngineConfigurationChange,
                               object: nil, queue: .main) { [weak self] _ in
                guard let self, self.isListening else { return }
                self.stopListening()
                self.startListening(after: 0.3)
            }
        ]
    }

    // MARK: Listening

    private func startListening(after delay: TimeInterval) {
        let expected = session
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.session == expected else { return }
            self.startListening()
        }
    }

    private func startListening() {
        guard isOn, canListen, !isListening, !isSpeaking else { return }
        guard let recognizer, recognizer.isAvailable else {
            cannotListen = true
            return
        }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        // There is no usable microphone, for example on some simulators.
        guard format.sampleRate > 0, format.channelCount > 0 else {
            cannotListen = true
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // Keeps the audio on the device whenever the iPhone supports it.
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            cannotListen = true
            return
        }

        self.request = request
        session += 1
        let current = session
        let started = Date()
        isListening = true
        cannotListen = false
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let heard = result?.bestTranscription.formattedString
            let hasEnded = error != nil || result?.isFinal == true
            DispatchQueue.main.async {
                self?.handle(heard: heard, hasEnded: hasEnded, session: current, started: started)
            }
        }
    }

    private func handle(heard: String?, hasEnded: Bool, session: Int, started: Date) {
        guard isOn, session == self.session else { return }
        if let heard, let command = VoiceCommand(heard: heard) {
            quickFailures = 0
            stopListening()
            onCommand?(command)
            // Commands that say something listen again once they finish speaking.
            if !isSpeaking { startListening(after: 0.3) }
        } else if hasEnded {
            // Recognition ends by itself after a while, so start it again.
            // Give up if it keeps failing straight away.
            quickFailures = Date().timeIntervalSince(started) < 1 ? quickFailures + 1 : 0
            stopListening()
            if quickFailures < 5 {
                startListening(after: 0.5)
            } else {
                cannotListen = true
            }
        }
    }

    private func stopListening() {
        session += 1
        guard isListening else { return }
        isListening = false
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
    }
}

private final class SpeechDelegate: NSObject, AVSpeechSynthesizerDelegate {
    /// Only the newest speech counts, so replaced ones don't restart listening.
    var current: AVSpeechUtterance?
    var onFinish: (() -> Void)?

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.current === utterance else { return }
            self.current = nil
            self.onFinish?()
        }
    }
}
