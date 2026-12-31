import Foundation
import AVFoundation

/// On-device spoken coaching powered by AVSpeechSynthesizer with cooldown protection.
@MainActor
final class AudioCoach {
    private let synthesizer = AVSpeechSynthesizer()
    private var lastSpokenTime: Date?
    private let minGlobalGapSeconds: TimeInterval = 8.0

    func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        try? session.setActive(true, options: [])
    }

    func speak(_ text: String, force: Bool = false) {
        let now = Date()
        if !force, let last = lastSpokenTime, now.timeIntervalSince(last) < minGlobalGapSeconds {
            return
        }
        lastSpokenTime = now

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .word)
        }

        configureAudioSession()
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.04
        utterance.pitchMultiplier = 1.0
        utterance.volume = 0.95
        synthesizer.speak(utterance)
    }

    func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
