import SwiftUI
import AVFoundation

// MARK: - Spoken article player
// Dataset articles have narration text rather than an audio recording. The
// controls match the recorded player, but duration and seeking are estimates:
// speech synthesis cannot seek by time, so we map time to a word in the script.
struct SpeechPlayerView: View {
    @Environment(NewsStore.self) private var store
    let article: Article
    private var script: String { article.audioScript }
    private var category: String { article.category }
    private var estimatedDuration: Int { article.estimatedSpeechDuration }
    var startsAutomatically = false
    var onFinished: () -> Void = {}

    @State private var synthesizer = AVSpeechSynthesizer()
    @State private var observer = SpeechProgressObserver()
    @State private var isPlaying = false
    @State private var isScrubbing = false
    @State private var position: Double = 0

    // Use the dataset's estimate, or a reading-speed estimate if it is missing.
    private var duration: Double {
        if estimatedDuration > 0 { return Double(estimatedDuration) }
        let wordCount = script.split(whereSeparator: \.isWhitespace).count
        return max(1, Double(wordCount) / 150 * 60)
    }

    var body: some View {
        VStack(spacing: 4) {
            Slider(value: Binding(
                get: { position },
                set: { value in
                    position = value
                    if !isScrubbing {
                        seek(to: value)
                    }
                }
            ), in: 0...max(duration, 1), onEditingChanged: { editing in
                isScrubbing = editing
                if !editing { seek(to: position) }
            })
            .tint(.neonOrange)
            .accessibilityLabel("Narration position")
            .accessibilityValue("Approximately \(timeString(position)) of \(timeString(duration))")

            HStack {
                Text(timeString(position))
                Spacer()
                Label(timeString(duration), systemImage: "clock")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)

            HStack(spacing: 40) {
                Button {
                    seek(to: max(0, position - 10))
                } label: {
                    Image(systemName: "gobackward.10")
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                }
                .accessibilityLabel("Go back approximately 10 seconds")

                Button {
                    if isPlaying {
                        synthesizer.pauseSpeaking(at: .immediate)
                        isPlaying = false
                    } else if synthesizer.isPaused {
                        synthesizer.continueSpeaking()
                        isPlaying = true
                    } else {
                        if position >= duration { position = 0 }
                        startNarration(at: position)
                    }
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(.black)
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                        .background(Color.neonOrange, in: Circle())
                }
                .accessibilityLabel(isPlaying ? "Pause narration" : "Play narration")

                Button {
                    seek(to: min(duration, position + 10))
                } label: {
                    Image(systemName: "goforward.10")
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                }
                .accessibilityLabel("Go forward approximately 10 seconds")
            }
            .font(.body)
            .foregroundStyle(.white)

        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(LinearGradient.listening, in: RoundedRectangle(cornerRadius: 16))
        .onAppear {
            synthesizer.delegate = observer
            // Restore the last approximate speech position, but replay completed
            // articles from the start. Opening alone never starts playback.
            position = Double(article.listenedSeconds) >= duration ? 0 : Double(article.listenedSeconds)
            if startsAutomatically { startNarration(at: position) }
        }
        .onDisappear {
            // Clear the active utterance before stopping, so stale callbacks cannot
            // advance the queue after the listener has left the article.
            observer.activeUtterance = nil
            synthesizer.stopSpeaking(at: .immediate)
            isPlaying = false
        }
        // Save the estimated position for the Continue Listening card and resume.
        .onChange(of: position) { _, seconds in
            store.updateListeningPosition(article, seconds: Int(seconds))
        }
        .onChange(of: observer.characterOffset) { _, offset in
            guard !isScrubbing, isPlaying else { return }
            position = duration * Double(offset) / Double(max((script as NSString).length, 1))
        }
        .onChange(of: observer.didFinish) { _, finished in
            guard finished else { return }
            position = duration
            isPlaying = false
            onFinished()
        }
        .task(id: isPlaying) {
            guard isPlaying else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
                if synthesizer.isSpeaking && !synthesizer.isPaused {
                    store.recordListening(category: category, seconds: 0.3)
                }
            }
        }
    }

    // Move to an approximate word position. Restart speech only if it was already
    // playing; seeking while paused must not start audio without a Play tap.
    private func seek(to seconds: Double) {
        let wasPlaying = isPlaying
        observer.activeUtterance = nil
        synthesizer.stopSpeaking(at: .immediate)
        position = min(max(seconds, 0), duration)
        if wasPlaying && position < duration {
            startNarration(at: position)
        } else {
            isPlaying = false
        }
    }

    private func startNarration(at seconds: Double) {
        let text = script as NSString
        let proposedOffset = min(max(Int(Double(text.length) * seconds / duration), 0), max(text.length - 1, 0))
        // Start on a word boundary to avoid speaking a partial word.
        let preceding = text.rangeOfCharacter(from: .whitespacesAndNewlines, options: .backwards,
                                              range: NSRange(location: 0, length: proposedOffset))
        let offset = preceding.location == NSNotFound ? 0 : NSMaxRange(preceding)
        let utterance = AVSpeechUtterance(string: text.substring(from: offset))
        observer.begin(utterance, offset: offset)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        synthesizer.speak(utterance)
        isPlaying = true
    }

    private func timeString(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// Delegate ranges identify the current word, not actual audio seconds. Ignore
// callbacks from utterances replaced by a seek or stopped on navigation.
@MainActor
@Observable
private final class SpeechProgressObserver: NSObject, AVSpeechSynthesizerDelegate {
    var activeUtterance: ObjectIdentifier?
    var characterOffset = 0
    var didFinish = false
    private var startingOffset = 0

    func begin(_ utterance: AVSpeechUtterance, offset: Int) {
        activeUtterance = ObjectIdentifier(utterance)
        startingOffset = offset
        characterOffset = offset
        didFinish = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       willSpeakRangeOfSpeechString range: NSRange,
                                       utterance: AVSpeechUtterance) {
        let identifier = ObjectIdentifier(utterance)
        let location = range.location
        Task { @MainActor in
            guard self.activeUtterance == identifier else { return }
            self.characterOffset = self.startingOffset + location
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didFinish utterance: AVSpeechUtterance) {
        let identifier = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard self.activeUtterance == identifier else { return }
            self.didFinish = true
        }
    }
}
