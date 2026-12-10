import SwiftUI
import Playgrounds

struct ContentView: View {
    // MARK: Shared app data
    // @State owns one NewsStore for this view's lifetime. The environment modifier
    // below makes that same instance available to every tab and its children.
    @State private var store: NewsStore
    @State private var player: PlaybackManager
    @State private var selectedTab = "today"
    @State private var showPlayer = false

    init() {
        let store = NewsStore()
        _store = State(initialValue: store)
        _player = State(initialValue: PlaybackManager(store: store))
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Today", systemImage: "newspaper", value: "today") {
                TodayView { selectedTab = "profile" }
                    .withMiniPlayer { showPlayer = true }
            }
            // MARK: Search navigation
            // Selecting this tab opens SearchView, which reads the shared store.
            Tab("Search", systemImage: "magnifyingglass", value: "search") {
                SearchView()
                    .withMiniPlayer { showPlayer = true }
            }
            Tab("Liked", systemImage: "heart", value: "liked") {
                LikedView()
                    .withMiniPlayer { showPlayer = true }
            }
            Tab("Profile", systemImage: "person.crop.circle", value: "profile") {
                ProfileView()
                    .withMiniPlayer { showPlayer = true }
            }
        }
        .tint(.warmGrey)
        // The design is dark only, so keep text and system controls light on the Void background.
        .preferredColorScheme(.dark)
        .environment(store)
        .environment(player)
        .sheet(isPresented: $showPlayer) {
            NavigationStack {
                if let article = player.article {
                    ArticleDetailView(article: article, queue: player.queue, playbackSessionID: player.sessionID ?? UUID())
                        .id(article.id)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Done") { showPlayer = false }
                            }
                        }
                }
            }
            .environment(store)
            .environment(player)
        }
    }
}

private extension View {
    func withMiniPlayer(openPlayer: @escaping () -> Void) -> some View {
        modifier(MiniPlayerContainer(openPlayer: openPlayer))
    }
}

private struct MiniPlayerContainer: ViewModifier {
    @Environment(PlaybackManager.self) private var player
    let openPlayer: () -> Void

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if player.openArticleCount == 0 {
                MiniPlaybackBar(openPlayer: openPlayer)
            }
        }
    }
}

#Preview {
    ContentView()
}

#Playground {
    let store = NewsStore()
    let likedTitles = store.liked.map { $0.title }
}
