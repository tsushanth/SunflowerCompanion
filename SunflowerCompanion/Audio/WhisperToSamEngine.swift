import Foundation
import AVFoundation
import Speech
import Combine

/// Hands-free voice loop for talking to Sam during a craving.
///
/// Reviews call out late-night urges as the moment users can't reach humans;
/// this engine lets them tap once, then converse with Sam through AirPods —
/// no screen, no typing. Built so the user can finish the conversation
/// while their phone is face-down on the nightstand.
///
/// Wire `SamResponder` to Sunflower's existing Claude-backed Sam endpoint —
/// the local mock here just gives reviewers something to demo offline.
@MainActor
final class WhisperToSamEngine: NSObject, ObservableObject {
    enum Phase: String {
        case idle
        case listening
        case thinking
        case speaking
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var transcript: String = ""
    @Published private(set) var samReply: String = ""
    @Published private(set) var turnCount: Int = 0

    private let recognizer = SFSpeechRecognizer(locale: .init(identifier: "en-US"))
    private let synth = AVSpeechSynthesizer()
    private let engine = AVAudioEngine()

    private var recognitionTask: SFSpeechRecognitionTask?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var silenceTimer: Task<Void, Never>?
    private var lastTranscriptAt: Date = .now

    private let responder: SamResponder

    init(responder: SamResponder = LocalSamResponder()) {
        self.responder = responder
        super.init()
        synth.delegate = self
    }

    // MARK: Public

    func start() async {
        guard await ensurePermissions() else {
            samReply = "I couldn't get mic permission — open Settings → Sunflower Companion."
            return
        }
        beginListening()
    }

    func stop() {
        silenceTimer?.cancel()
        teardownRecognition()
        synth.stopSpeaking(at: .immediate)
        phase = .idle
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: Permission

    private func ensurePermissions() async -> Bool {
        let speech = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0 == .authorized) }
        }
        let mic = await AVAudioApplication.requestRecordPermission()
        return speech && mic
    }

    // MARK: Listening

    private func beginListening() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            samReply = "Audio session failed: \(error.localizedDescription)"
            phase = .idle
            return
        }

        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            samReply = "Mic unavailable on this device."
            phase = .idle
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = recognizer?.supportsOnDeviceRecognition ?? false
        recognitionRequest = request

        node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            node.removeTap(onBus: 0)
            samReply = "Couldn't start mic: \(error.localizedDescription)"
            phase = .idle
            return
        }

        transcript = ""
        lastTranscriptAt = .now
        phase = .listening

        recognitionTask = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                Task { @MainActor in
                    self.transcript = result.bestTranscription.formattedString
                    self.lastTranscriptAt = .now
                }
            }
            if error != nil {
                Task { @MainActor in self.endTurnAndReply() }
            }
        }

        // End-of-turn detection: 1.4s of silence after the most recent transcript update.
        silenceTimer?.cancel()
        silenceTimer = Task { @MainActor [weak self] in
            while let self, !Task.isCancelled, self.phase == .listening {
                try? await Task.sleep(nanoseconds: 300_000_000)
                let elapsed = Date.now.timeIntervalSince(self.lastTranscriptAt)
                let hasSpeech = !self.transcript.trimmingCharacters(in: .whitespaces).isEmpty
                if hasSpeech, elapsed > 1.4 {
                    self.endTurnAndReply()
                    return
                }
            }
        }
    }

    private func teardownRecognition() {
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionTask?.finish()
        recognitionRequest = nil
        recognitionTask = nil
    }

    // MARK: Turn handling

    private func endTurnAndReply() {
        guard phase == .listening else { return }
        silenceTimer?.cancel()
        teardownRecognition()
        phase = .thinking
        turnCount += 1

        let userText = transcript

        Task {
            let reply = await responder.reply(toUserText: userText, turnIndex: turnCount)
            await MainActor.run {
                self.samReply = reply
                self.speak(reply)
            }
        }
    }

    private func speak(_ text: String) {
        phase = .speaking
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        utterance.pitchMultiplier = 1.02
        utterance.preUtteranceDelay = 0.2
        synth.speak(utterance)
    }
}

extension WhisperToSamEngine: @preconcurrency AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // Auto-continue the conversation — listen again unless the user explicitly stopped.
        Task { @MainActor in
            guard phase == .speaking else { return }
            beginListening()
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in phase = .idle }
    }
}
