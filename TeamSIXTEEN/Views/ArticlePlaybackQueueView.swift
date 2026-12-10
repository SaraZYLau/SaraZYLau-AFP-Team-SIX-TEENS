import SwiftUI

// Capture the browsing list when the detail opens. The shared player owns the
// actual queue and continues playing even when this view disappears.
struct ArticlePlaybackQueueView: View {
    @Environment(NewsStore.self) private var store
    @Environment(PlaybackManager.self) private var player
    @State private var queue: [Article]
    @State private var currentIndex: Int
    @State private var sessionID = UUID()

    init(article: Article, queue: [Article]) {
        _queue = State(initialValue: queue)
        _currentIndex = State(initialValue: queue.firstIndex { $0.id == article.id } ?? 0)
    }

    var body: some View {
        if queue.indices.contains(currentIndex) {
            let queuedArticle = queue[currentIndex]
            let article = store.articles.first { $0.id == queuedArticle.id } ?? queuedArticle
            ArticleDetailView(article: article, queue: queue, playbackSessionID: sessionID)
                .id(article.id)
                .onChange(of: player.article?.id) { _, newID in
                    // Only follow a queue that was started from this detail view.
                    guard player.sessionID == sessionID,
                          let index = queue.firstIndex(where: { $0.id == newID }) else { return }
                    currentIndex = index
                }
        }
    }
}
