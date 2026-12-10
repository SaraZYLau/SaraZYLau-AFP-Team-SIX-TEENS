import SwiftUI
import AVFoundation

// MARK: - Article detail audio player
// ArticleDetailView presents these controls. PlaybackManager owns the shared
// player, so audio continues when the listener leaves the detail screen.
struct SharedPlaybackControls: View {
    @Environment(PlaybackManager.self) private var player
    @Environment(NewsStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let article: Article
    let queue: [Article]
    let sessionID: UUID
    // Local position follows PlaybackManager except while the user is scrubbing.
    @State private var position: Double = 0
    @State private var isScrubbing = false
    @State private var waveform: [CGFloat] = []
    @State private var audioLevel: Double = 0

    private var isCurrent: Bool { player.article?.id == article.id }
    private var duration: Double {
        isCurrent ? max(player.duration, 1) : Double(max(article.playbackDurationSeconds, 1))
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 6) {
                Image(systemName: "waveform")
                    .foregroundStyle(Color(red: 1, green: 0.75, blue: 0.48))
                Text("AUDIO STORY")
                    .tracking(1.1)
                Spacer()
                Text(isCurrent && player.isPlaying ? "PLAYING" : "READY TO PLAY")
                    .tracking(0.8)
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white.opacity(0.7))

            // MARK: Waveform, playhead and scrubbing
            // Horizontal drag location maps to a time in the current article.
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    WaveformTrack(levels: waveform, progress: position / duration, audioLevel: audioLevel)

                    // A narrow, rounded capsule is one visible waveform line.
                    Capsule()
                        .fill(Color.white)
                        .frame(width: 2, height: 46)
                        .shadow(color: Color.neonOrange.opacity(0.8), radius: 3)
                        .offset(x: max(0, min(geometry.size.width - 2, (position / duration) * geometry.size.width - 1)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isScrubbing = true
                            position = min(max(value.location.x / max(geometry.size.width, 1), 0), 1) * duration
                        }
                        .onEnded { value in
                            let target = min(max(value.location.x / max(geometry.size.width, 1), 0), 1) * duration
                            seek(to: target)
                            isScrubbing = false
                        }
                )
                .accessibilityElement()
                .accessibilityLabel("Playback position")
                .accessibilityValue("\(timeString(position)) of \(timeString(duration))")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: seek(to: min(duration, position + 10))
                    case .decrement: seek(to: max(0, position - 10))
                    @unknown default: break
                    }
                }
            }
            .frame(height: 52)

            HStack {
                Text(timeString(position))
                Spacer()
                Label(timeString(duration), systemImage: "clock")
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.white.opacity(0.75))

            // MARK: Playback controls
            // All three actions use the same PlaybackManager as MiniPlaybackBar.
            HStack(spacing: 36) {
                Button { seek(to: max(0, position - 10)) } label: {
                    Image(systemName: "gobackward.10")
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                }
                .accessibilityLabel("Go back 10 seconds")

                Button {
                    player.toggle(article: article, queue: queue, sessionID: sessionID)
                } label: {
                    Image(systemName: isCurrent && player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.void)
                        .frame(width: 56, height: 56)
                        .background(LinearGradient(colors: [Color(red: 1, green: 0.72, blue: 0.36), Color(red: 1, green: 0.32, blue: 0.28)], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                }
                .accessibilityLabel(isCurrent && player.isPlaying ? "Pause" : "Play")

                Button { seek(to: min(duration, position + 10)) } label: {
                    Image(systemName: "goforward.10")
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                }
                .accessibilityLabel("Go forward 10 seconds")
            }
            .font(.body)
            .foregroundStyle(.white)

            if isCurrent, let message = player.errorMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .background {
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(
                    colors: [Color(red: 0.27, green: 0.14, blue: 0.52), Color(red: 0.12, green: 0.08, blue: 0.32)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay {
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(.white.opacity(0.12), lineWidth: 1)
                }
        }
        // MARK: Live level and waveform loading
        // Poll only while this recording is playing and motion is allowed.
        .task(id: isCurrent && player.isPlaying && article.audioFileName != nil && !reduceMotion) {
            audioLevel = 0
            guard isCurrent && player.isPlaying && article.audioFileName != nil && !reduceMotion else { return }
            while !Task.isCancelled {
                audioLevel = player.audioLevel()
                do {
                    try await Task.sleep(for: .milliseconds(100))
                } catch {
                    return
                }
            }
        }
        // Decode samples off the main actor; cancel the work if the view changes.
        .task(id: article.audioFileName) {
            waveform = []
            guard let name = article.audioFileName else { return }
            let task = Task.detached(priority: .utility) {
                WaveformSamples.load(fileName: name)
            }
            let samples = await withTaskCancellationHandler {
                await task.value
            } onCancel: {
                task.cancel()
            }
            guard !Task.isCancelled else { return }
            waveform = samples
        }
        // Sync the visible playhead with the shared player or saved position.
        .onAppear {
            let saved = store.articles.first { $0.id == article.id }?.listenedSeconds ?? article.listenedSeconds
            position = isCurrent ? player.position : min(Double(saved), duration)
        }
        .onChange(of: player.position) { _, newPosition in
            if isCurrent && !isScrubbing { position = min(newPosition, duration) }
        }
        .onChange(of: player.article?.id) { _, _ in
            if isCurrent && !isScrubbing { position = min(player.position, duration) }
        }
    }

    private func seek(to seconds: Double) {
        if isCurrent {
            player.seek(to: seconds)
            position = player.position
        } else {
            // Seeking a different article must not interrupt the current one.
            position = min(max(seconds, 0), duration)
            store.updateListeningPosition(article, seconds: Int(position))
        }
    }

    private func timeString(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Waveform display
// WaveformSamples supplies the recorded peaks; PlaybackManager supplies the
// live level that animates bars near the current playback position.
private struct WaveformTrack: View {
    // Base heights from the recording, playback fraction (0...1), and the
    // current measured loudness (0...1), respectively.
    let levels: [CGFloat]
    let progress: Double
    let audioLevel: Double

    var body: some View {
        // GeometryReader measures the available screen width, not audio length.
        // 64 is a visual choice: more bars show more detail but need more space.
        GeometryReader { geometry in
            let count = 64
            let slotWidth = geometry.size.width / CGFloat(count)
            // Slots touch; the gap comes from each capsule being narrower than its slot.
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { index in
                    // Use a small placeholder while recorded peaks are unavailable.
                    let level = levels.count == count ? levels[index] : 0.15
                    // Distance is measured on a 0...1 timeline; nearby bars respond
                    // most strongly to the live audio level.
                    let distance = abs(Double(index) / Double(count - 1) - progress)
                    // Bars before the playhead use the played gradient.
                    let played = Double(index) / Double(count) < progress
                    // Fade the effect to zero as a bar moves away from the playhead.
                    let emphasis = max(0, 1 - distance / 0.16) * audioLevel
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: played
                                    ? [Color(red: 1, green: 0.72, blue: 0.30), Color(red: 1, green: 0.30, blue: 0.35)]
                                    : [Color(red: 1, green: 0.53, blue: 0.73), Color(red: 0.76, green: 0.50, blue: 1)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        // Base height comes from the file; live emphasis grows nearby bars.
                        // The minimum height keeps quiet sections visible.
                        .frame(width: min(2, slotWidth), height: max(4, level * 34 * (1 + emphasis * 0.5)))
                        .frame(width: slotWidth)
                }
            }
            .frame(maxHeight: .infinity)
        }
        // Linear changes at a steady rate; ease-out starts quickly and slows down.
        .animation(.linear(duration: 0.3), value: progress)
        .animation(.easeOut(duration: 0.1), value: audioLevel)
    }
}

// Decode the recording away from the main actor and summarize its peaks into
// evenly spaced bars, so the waveform represents the whole recording.
private enum WaveformSamples {
    nonisolated static func load(fileName: String) -> [CGFloat] {
        guard let files = FileManager.default.enumerator(at: Bundle.main.bundleURL, includingPropertiesForKeys: nil) else { return [] }
        var fileURL: URL?
        for case let url as URL in files where url.lastPathComponent == fileName {
            fileURL = url
            break
        }
        guard let fileURL, let file = try? AVAudioFile(forReading: fileURL),
              file.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096) else { return [] }

        // Divide any recording into 64 equal time sections. Each peak starts
        // at zero and stores the largest sample magnitude found in that section.
        let count = 64
        var peaks = [Float](repeating: 0, count: count)
        var offset: AVAudioFramePosition = 0
        while offset < file.length && !Task.isCancelled {
            do { try file.read(into: buffer) } catch { return [] }
            let frames = Int(buffer.frameLength)
            guard frames > 0, let channels = buffer.floatChannelData else { break }
            let channelCount = Int(buffer.format.channelCount)
            for frame in 0..<frames {
                // Map this sample's position to its section number (0...63).
                let bin = min(count - 1, Int((offset + AVAudioFramePosition(frame)) * AVAudioFramePosition(count) / file.length))
                for channel in 0..<channelCount {
                    peaks[bin] = max(peaks[bin], abs(channels[channel][frame]))
                }
            }
            offset += AVAudioFramePosition(frames)
        }
        guard !Task.isCancelled, let maximum = peaks.max(), maximum > 0 else { return [] }
        // Normalize against the loudest section. The square root makes quieter
        // sections more visible, and the minimum prevents completely flat bars.
        return peaks.map { CGFloat(max(0.08, sqrt($0 / maximum))) }
    }
}

// MARK: - Mini player
// ContentView uses this compact bar to control the same PlaybackManager.
struct MiniPlaybackBar: View {
    @Environment(PlaybackManager.self) private var player
    let openPlayer: () -> Void

    var body: some View {
        if let article = player.article, player.dismissedMiniPlayerArticleID != article.id {
            HStack(spacing: 10) {
                Button(action: openPlayer) {
                    HStack(spacing: 10) {
                        ArticleImage(article: article)
                            .frame(width: 42, height: 42)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(article.title)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                            Text(article.desk)
                                .font(.caption)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open player: \(article.title)")

                Button { player.toggleCurrent() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .foregroundStyle(.black)
                        .frame(width: 36, height: 36)
                        .background(
                            LinearGradient(colors: [Color(red: 1, green: 0.72, blue: 0.36), Color(red: 1, green: 0.32, blue: 0.28)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: Circle()
                        )
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                }
                .accessibilityLabel(player.isPlaying ? "Pause" : "Play")

                Button {
                    player.dismissedMiniPlayerArticleID = article.id
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: minimumTapTarget, height: minimumTapTarget)
                }
                .accessibilityLabel("Close mini player")
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(LinearGradient.listening, in: RoundedRectangle(cornerRadius: 10))
            .overlay(alignment: .bottom) {
                GeometryReader { geometry in
                    Capsule()
                        .fill(Color.neonOrange)
                        .frame(width: geometry.size.width * min(max(player.position / max(player.duration, 1), 0), 1), height: 2)
                }
                .frame(height: 2)
                .padding(.horizontal, 6)
                .accessibilityHidden(true)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 4)
        }
    }
}
