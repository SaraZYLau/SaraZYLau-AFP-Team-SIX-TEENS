//
//  ArticleDetailView.swift
//  TeamSIXTEEN
//
//  Created by Sara on 3/12/2026.
//

import SwiftUI
import SafariServices

// Screen 2 • Article (with the saved state)
struct ArticleDetailView: View {
    @Environment(NewsStore.self) private var store
    @Environment(PlaybackManager.self) private var player
    let article: Article
    var queue: [Article] = []
    var playbackSessionID = UUID()

    // Ask the store, so the heart stays correct after tapping it.
    private var isLiked: Bool { store.isLiked(article) }

    @State private var showSavedToast = false
    @State private var showOriginalArticle = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                ArticleImage(article: article, symbolFont: .system(size: 56))
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(alignment: .topLeading) {
                        PublisherBadge(article: article)
                            .padding(10)
                    }

                VStack(alignment: .leading, spacing: 10) {
                    Text(article.title)
                        .font(.title.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    // The imported dataset does not include author names.
                    Text(article.author.isEmpty ? "\(article.desk) · \(article.date)" : "By \(article.author) · \(article.desk) · \(article.date)")
                        .font(.caption)
                        .foregroundStyle(.white)
                }

                // The shared player continues even after this screen is closed.
                if article.audioFileName != nil || !article.audioScript.isEmpty {
                    SharedPlaybackControls(article: article, queue: queue.isEmpty ? [article] : queue, sessionID: playbackSessionID)
                }

                // MARK: Imported summary
                // Dataset articles include summary text. Existing curated articles
                // can instead show their separate key points farther down the page.
                if !article.summary.isEmpty && article.keyPoints.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("SUMMARY")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        Text(article.summary)
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if article.originalURL != nil {
                    // Open the selected article's source in the in-app Safari view.
                    Button {
                        showOriginalArticle = true
                    } label: {
                        Label("Read original article", systemImage: "arrow.up.right")
                            .labelStyle(TrailingIconLabelStyle())
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .contentShape(RoundedRectangle(cornerRadius: 16))
                            .background {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(LinearGradient.listening)
                            }
                    }
                    .foregroundStyle(.primary)
                } else {
                    Text("Original article link unavailable")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !article.keyPoints.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("\(article.keyPoints.count) KEY POINTS")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .center)
                        KeyPointsCarousel(points: article.keyPoints, showsContinue: false, onFinish: {})
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        // The landing page follows the most recently opened article.
        .onAppear {
            store.markRecentlyOpened(article)
            player.openArticleCount += 1
        }
        .onDisappear { player.openArticleCount = max(0, player.openArticleCount - 1) }
        .voidScreen()
        .sheet(isPresented: $showOriginalArticle) {
            if let url = article.originalURL {
                OriginalArticleBrowser(url: url)
                    .ignoresSafeArea()
            }
        }
        .overlay(alignment: .bottom) {
            if showSavedToast {
                savedToast
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        // Hides the toast a couple of seconds after it appears.
        .task(id: showSavedToast) {
            guard showSavedToast else { return }
            try? await Task.sleep(for: .seconds(2))
            withAnimation { showSavedToast = false }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: article.title) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.toggleLike(article)
                    // Only notify when the article was just saved, not removed.
                    withAnimation { showSavedToast = isLiked }
                } label: {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                }
                .accessibilityLabel(isLiked ? "Remove from Liked" : "Save to Liked")
            }
        }
    }

    // The little "Saved to Liked" notification that slides up from the bottom.
    private var savedToast: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.neonOrange)
            Text("Saved to Liked")
                .foregroundStyle(.white)
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.electric, in: Capsule())
        .shadow(radius: 8, y: 4)
        .padding(.bottom, 24)
        .accessibilityAddTraits(.isStaticText)
    }


}

private struct KeyPointsCarousel: View {
    let points: [String]
    var showsContinue = true
    let onFinish: () -> Void
    @State private var selectedIndex = 0
    @ScaledMetric(relativeTo: .body) private var cardHeight = 205
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !points.isEmpty {
            let current = min(selectedIndex, points.count - 1)
            GeometryReader { geometry in
                let width = min(geometry.size.width * 0.58, 230)
                ZStack {
                    if points.count > 2 {
                        sideCard(at: (current - 1 + points.count) % points.count, direction: -1, width: width)
                    }
                    if points.count > 1 {
                        sideCard(at: (current + 1) % points.count, direction: 1, width: width)
                    }
                    pointCard(at: current, selected: true)
                        .frame(width: width)
                        .zIndex(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .simultaneousGesture(
                    DragGesture(minimumDistance: 20)
                        .onEnded { value in
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            move(by: value.translation.width < 0 ? 1 : -1)
                        }
                )
            }
            .frame(height: cardHeight + 20)
            .accessibilityElement(children: .contain)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: move(by: 1)
                case .decrement: move(by: -1)
                @unknown default: break
                }
            }

            Text("\(current + 1) of \(points.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.white.opacity(0.7))
                .frame(maxWidth: .infinity)

            if showsContinue {
                Button {
                    move(by: 1)
                } label: {
                    Text(current == points.count - 1 ? "Continue to listening" : "Next point")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.void)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.neonOrange, in: Capsule())
                }
            }
        }
    }

    private func sideCard(at index: Int, direction: CGFloat, width: CGFloat) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { selectedIndex = index }
        } label: {
            pointCard(at: index, selected: false)
        }
        .buttonStyle(.plain)
        .frame(width: width)
        .scaleEffect(0.86)
        .compositingGroup()
        .opacity(0.55)
        .offset(x: direction * width * 0.55)
        .accessibilityLabel("Show key point \(index + 1)")
    }

    private func move(by amount: Int) {
        let current = min(selectedIndex, points.count - 1)
        if amount > 0 && current == points.count - 1 {
            onFinish()
            return
        }
        guard points.count > 1, current + amount >= 0 else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            selectedIndex = current + amount
        }
    }

    private func pointCard(at index: Int, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("0\(index + 1)")
                    .font(.caption.weight(.heavy).monospacedDigit())
                    .foregroundStyle(Color.void)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.neonOrange, in: Capsule())
                Spacer()
                Image(systemName: "sparkle")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.neonOrange.opacity(0.85))
            }
            ScrollView {
                Text(points[index])
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDisabled(!selected)
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(height: cardHeight, alignment: .top)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(
                    colors: [Color(red: 0.38, green: 0.20, blue: 0.72), Color(red: 0.14, green: 0.08, blue: 0.36)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay {
                    if selected {
                        KeyPointGlow(reduceMotion: reduceMotion)
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.cardOutline, lineWidth: 1)
                    }
                }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct KeyPointGlow: View {
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let angle = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate * 45
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    AngularGradient(
                        colors: [Color.neonOrange.opacity(0.55), Color.purple.opacity(0.45), .clear, Color.purple.opacity(0.45), Color.neonOrange.opacity(0.55)],
                        center: .center,
                        angle: .degrees(angle)
                    ),
                    lineWidth: 1.5
                )
                .shadow(color: .neonOrange.opacity(0.25), radius: 4)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// Safari displays the original web page inside the app and provides its own
// navigation and Done controls. The URL comes from the selected article.
private struct OriginalArticleBrowser: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) { }
}

// Puts the icon after the text, like "Read original article ↗".
struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}

#Preview {
    let store = NewsStore()
    NavigationStack {
        ArticleDetailView(article: articleSamples[0])
    }
    .environment(store)
    .environment(PlaybackManager(store: store))
}
