import AVFoundation
import Foundation
import Observation
import MediaPlayer
import UIKit

// One player is owned by ContentView, so navigating away from an article does
// not destroy playback. A queue is captured when the listener presses Play.
@MainActor
@Observable
final class PlaybackManager: NSObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    private let store: NewsStore
    private let synthesizer = AVSpeechSynthesizer()
    private var audio: AVAudioPlayer?
    private var activeSpeech: ObjectIdentifier?
    private var speechOffset = 0
    private var queueIndex = 0
    private var progressTask: Task<Void, Never>?
    private var activationID: UUID?
    private var artworkTask: Task<Void, Never>?
    private var nowPlayingInfo: [String: Any] = [:]

    var openArticleCount = 0
    var dismissedMiniPlayerArticleID: UUID?
    private(set) var article: Article?
    private(set) var queue: [Article] = []
    private(set) var sessionID: UUID?
    private(set) var isPlaying = false
    private(set) var position: Double = 0
    private(set) var duration: Double = 0
    private(set) var errorMessage: String?

    init(store: NewsStore) {
        self.store = store
        super.init()
        synthesizer.delegate = self
        setUpRemoteCommands()
    }

    func toggle(article selected: Article, queue: [Article], sessionID: UUID) {
        dismissedMiniPlayerArticleID = nil
        if article?.id != selected.id {
            start(selected, queue: queue, sessionID: sessionID, fromBeginning: false)
        } else if isPlaying || activationID != nil {
            pause()
        } else {
            resume()
        }
    }

    func toggleCurrent() {
        guard article != nil else { return }
        if isPlaying || activationID != nil { pause() } else { resume() }
    }

    func seek(to seconds: Double) {
        guard let article else { return }
        let target = min(max(0, seconds), duration)
        if article.audioFileName != nil {
            audio?.currentTime = min(target, max(0, duration - 0.1))
            position = audio?.currentTime ?? target
        } else {
            let wasPlaying = isPlaying
            activeSpeech = nil
            synthesizer.stopSpeaking(at: .immediate)
            position = target
            if wasPlaying && target < duration {
                speak(article.audioScript, at: target)
            } else {
                isPlaying = false
                progressTask?.cancel()
            }
        }
        savePosition()
        updateNowPlaying()
    }

    private func start(_ selected: Article, queue: [Article], sessionID: UUID, fromBeginning: Bool) {
        stopCurrent()
        self.queue = queue
        self.queueIndex = queue.firstIndex { $0.id == selected.id } ?? 0
        self.sessionID = sessionID
        article = store.articles.first { $0.id == selected.id } ?? selected
        guard let article else { return }
        errorMessage = nil
        store.markRecentlyOpened(article)
        duration = Double(max(article.playbackDurationSeconds, 1))
        position = fromBeginning || Double(article.listenedSeconds) >= duration ? 0 : Double(article.listenedSeconds)

        if let name = article.audioFileName {
            guard let url = Self.findAudio(name), let player = try? AVAudioPlayer(contentsOf: url) else {
                errorMessage = "This audio recording could not be loaded."
                return
            }
            audio = player
            player.delegate = self
            player.isMeteringEnabled = true
            duration = player.duration
        }
        loadNowPlayingInfo(for: article)
        resume()
    }

    private func resume() {
        guard article != nil else { return }
        let id = UUID()
        activationID = id
        Task {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio)
                let activated = try await session.activate()
                guard activationID == id else { return }
                activationID = nil
                guard activated else {
                    errorMessage = "Audio could not be started."
                    return
                }
                startPlayback()
            } catch {
                guard activationID == id else { return }
                activationID = nil
                errorMessage = "Audio could not be started."
            }
        }
    }

    private func startPlayback() {
        guard let article else { return }
        if position >= duration { position = 0 }
        if article.audioFileName != nil {
            guard let audio else {
                errorMessage = "This audio recording could not be loaded."
                return
            }
            audio.currentTime = min(position, max(0, duration - 0.1))
            guard audio.play() else {
                errorMessage = "Audio could not be started."
                return
            }
            isPlaying = true
        } else if synthesizer.isPaused {
            isPlaying = synthesizer.continueSpeaking()
        } else if !article.audioScript.isEmpty {
            speak(article.audioScript, at: position)
        }
        if isPlaying { startProgressUpdates() }
        updateNowPlaying()
    }

    // SharedPlaybackControls polls this meter while a recording is playing.
    // Map the loudest channel from decibels into a 0...1 animation value.
    func audioLevel() -> Double {
        guard isPlaying, let audio, audio.isPlaying else { return 0 }
        audio.updateMeters()
        let decibels = (0..<audio.numberOfChannels)
            .map { audio.averagePower(forChannel: $0) }
            .max() ?? -160
        return min(1, max(0, Double((decibels + 50) / 50)))
    }

    private func pause() {
        activationID = nil
        audio?.pause()
        if synthesizer.isSpeaking { synthesizer.pauseSpeaking(at: .immediate) }
        if let audio { position = audio.currentTime }
        isPlaying = false
        progressTask?.cancel()
        savePosition()
        updateNowPlaying()
    }

    private func stopCurrent() {
        activationID = nil
        progressTask?.cancel()
        artworkTask?.cancel()
        if let audio, audio.isPlaying { position = audio.currentTime }
        savePosition()
        audio?.stop()
        audio = nil
        activeSpeech = nil
        synthesizer.stopSpeaking(at: .immediate)
        isPlaying = false
    }

    private func speak(_ script: String, at seconds: Double) {
        let text = script as NSString
        guard text.length > 0 else { return }
        let proposed = min(max(Int(Double(text.length) * seconds / max(duration, 1)), 0), text.length - 1)
        let previous = text.rangeOfCharacter(from: .whitespacesAndNewlines, options: .backwards,
                                              range: NSRange(location: 0, length: proposed))
        let offset = previous.location == NSNotFound ? 0 : NSMaxRange(previous)
        let utterance = AVSpeechUtterance(string: text.substring(from: offset))
        speechOffset = offset
        activeSpeech = ObjectIdentifier(utterance)
        synthesizer.speak(utterance)
        isPlaying = true
    }

    // Update the player UI and save listening progress once per second.
    private func startProgressUpdates() {
        progressTask?.cancel()
        progressTask = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard let self, self.isPlaying, let article = self.article else { return }
                if let audio = self.audio {
                    if audio.isPlaying {
                        self.position = audio.currentTime
                        self.store.recordListening(category: article.category, seconds: 1)
                    }
                } else if self.synthesizer.isSpeaking && !self.synthesizer.isPaused {
                    self.store.recordListening(category: article.category, seconds: 1)
                }
                self.savePosition()
            }
        }
    }

    private func savePosition() {
        guard let article else { return }
        store.updateListeningPosition(article, seconds: Int(position))
    }

    // Complete the current article and start the next playable queue item.
    private func finished() {
        guard let current = article else { return }
        // Keep completed progress at or above the duration when saved as seconds.
        position = duration.rounded(.up)
        store.updateListeningPosition(current, seconds: Int(position))
        isPlaying = false
        progressTask?.cancel()
        updateNowPlaying()
        guard let sessionID, let next = queue.indices.dropFirst(queueIndex + 1).first(where: {
            queue[$0].audioFileName != nil || !queue[$0].audioScript.isEmpty
        }) else { return }
        start(queue[next], queue: queue, sessionID: sessionID, fromBeginning: true)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let identifier = ObjectIdentifier(player)
        Task { @MainActor in
            guard flag, let current = self.audio, ObjectIdentifier(current) == identifier else { return }
            self.finished()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       willSpeakRangeOfSpeechString range: NSRange,
                                       utterance: AVSpeechUtterance) {
        let identifier = ObjectIdentifier(utterance)
        let offset = range.location
        Task { @MainActor in
            guard self.activeSpeech == identifier, let article = self.article else { return }
            self.position = self.duration * Double(self.speechOffset + offset) / Double(max((article.audioScript as NSString).length, 1))
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let identifier = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard self.activeSpeech == identifier else { return }
            self.activeSpeech = nil
            self.finished()
        }
    }

    // MARK: - Lock Screen and Control Center

    /// Sets the title, author, and length shown on the Lock Screen, then fetches the artwork.
    private func loadNowPlayingInfo(for article: Article) {
        nowPlayingInfo = [
            MPMediaItemPropertyTitle: article.title,
            MPMediaItemPropertyArtist: article.author,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue
        ]
        if let imageURL = article.imageURL {
            artworkTask = Task { await loadArtwork(from: imageURL) }
        }
    }

    /// Sends the current position and play/pause state to the Lock Screen.
    /// The system advances the progress bar by itself, so this only runs when something changes.
    private func updateNowPlaying() {
        guard article != nil else { return }
        var info = nowPlayingInfo
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = position
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    /// Downloads the article image and shows it as the Lock Screen artwork.
    private func loadArtwork(from url: URL) async {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data),
              !Task.isCancelled else { return }
        nowPlayingInfo[MPMediaItemPropertyArtwork] = Self.makeArtwork(from: image)
        updateNowPlaying()
    }

    /// The system asks for the image on a background thread, so this closure must not be tied to the main actor.
    nonisolated private static func makeArtwork(from image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }

    /// Connects the Lock Screen, Control Center, and headphone buttons. The manager
    /// lives as long as the app, so these are set up once and never removed.
    private func setUpRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            guard let self, self.article != nil else { return .noActionableNowPlayingItem }
            if !self.isPlaying { self.resume() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            guard let self, self.article != nil else { return .noActionableNowPlayingItem }
            if self.isPlaying { self.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            guard let self, self.article != nil else { return .noActionableNowPlayingItem }
            self.toggleCurrent()
            return .success
        }

        // Matches the 10 second skip buttons in the app.
        center.skipForwardCommand.preferredIntervals = [10]
        center.skipForwardCommand.addTarget { [weak self] _ in
            guard let self, self.article != nil else { return .noActionableNowPlayingItem }
            self.seek(to: self.position + 10)
            return .success
        }
        center.skipBackwardCommand.preferredIntervals = [10]
        center.skipBackwardCommand.addTarget { [weak self] _ in
            guard let self, self.article != nil else { return .noActionableNowPlayingItem }
            self.seek(to: self.position - 10)
            return .success
        }

        // Dragging the Lock Screen progress bar.
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self, self.article != nil,
                  let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self.seek(to: event.positionTime)
            return .success
        }
    }

    private static func findAudio(_ name: String) -> URL? {
        guard let files = FileManager.default.enumerator(at: Bundle.main.bundleURL, includingPropertiesForKeys: nil) else { return nil }
        for case let url as URL in files where url.lastPathComponent == name { return url }
        return nil
    }
}
