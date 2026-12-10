//
//  AudioFilePlayer.swift
//  TeamSIXTEEN
//
//  Created by Sahaya Merin Victor Babu on 6/12/2026.
//

import AVFoundation
import Observation

@MainActor
@Observable
final class AudioFilePlayer: NSObject, AVAudioPlayerDelegate {
    private(set) var duration = 0.0
    private(set) var didFinish = false
    private var player: AVAudioPlayer?
    var isPlaying: Bool { player?.isPlaying ?? false }
    var currentTime: Double { player?.currentTime ?? 0 }

    func load(_ fileName: String?) {
        player = nil
        duration = 0
        didFinish = false
        guard let fileName, let url = Self.find(fileName) else {
            print("Audio file not found in app:", fileName ?? "nil")
            return
        }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        player?.prepareToPlay()
        duration = player?.duration ?? 0
    }

    func play(at seconds: Double) {
        guard let player else { return }
        didFinish = false
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        player.currentTime = min(max(seconds, 0), max(duration - 0.1, 0))
        player.play()
    }

    func pause() { player?.pause() }

    func seek(to seconds: Double) {
        guard let player else { return }
        player.currentTime = min(max(seconds, 0), max(duration - 0.1, 0))
    }

    func stop() {
        player?.stop()
        player?.currentTime = 0
    }

    // AVFoundation reports a successful natural end separately from pause or stop.
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard flag else { return }
        Task { @MainActor in
            self.didFinish = true
        }
    }

    /// Searches the whole app bundle, so it works even if the file sits in a folder.
    private static func find(_ fileName: String) -> URL? {
        guard let files = FileManager.default.enumerator(at: Bundle.main.bundleURL,
                                                         includingPropertiesForKeys: nil) else { return nil }
        for case let url as URL in files where url.lastPathComponent == fileName {
            return url
        }
        return nil
    }
}
