import Foundation

#if os(iOS)
    import AVFoundation
#endif

/// Spoken cues in the Workout Player: "3, 2, 1" before a countdown ends, then "Bắt đầu" or
/// "Nghỉ" as the next step begins. Other audio (music) is ducked, not stopped. Silent on
/// platforms without speech.
@MainActor
final class PlayerVoice {
    #if os(iOS)
        private let synthesizer = AVSpeechSynthesizer()
        private let voice = AVSpeechSynthesisVoice(language: "vi-VN")
    #endif
    private var isActive = false

    func activate() {
        #if os(iOS)
            guard !isActive else { return }
            let audio = AVAudioSession.sharedInstance()
            try? audio.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
            isActive = (try? audio.setActive(true)) != nil
        #endif
    }

    func deactivate() {
        #if os(iOS)
            synthesizer.stopSpeaking(at: .immediate)
            guard isActive else { return }
            try? AVAudioSession.sharedInstance().setActive(
                false, options: .notifyOthersOnDeactivation)
            isActive = false
        #endif
    }

    /// "Ba", "Hai", "Một".
    func count(_ second: Int) {
        let words = [1: "Một", 2: "Hai", 3: "Ba"]
        if let word = words[second] { say(word) }
    }

    func say(_ text: String) {
        #if os(iOS)
            activate()
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = voice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate
            synthesizer.stopSpeaking(at: .immediate)
            synthesizer.speak(utterance)
        #endif
    }
}
