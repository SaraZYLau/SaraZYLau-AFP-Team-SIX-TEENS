//
//  LikedView.swift
//  TeamSIXTEEN
//
//  Created by Sara on 3/12/2026.
//

import SwiftUI

// The choices in the filter menu.
enum LikedSort: String, CaseIterable, Identifiable {
    case recent = "Recently liked"
    case shortest = "Shortest read"
    case title = "Title"

    var id: Self { self }
}

// Screen 3 • Liked library
struct LikedView: View {
    @Environment(NewsStore.self) private var store
    @State private var searchText = ""
    @State private var sortOrder = LikedSort.recent
    @State private var selectedArticle: Article?

    // Liked articles that match the search, in the chosen order.
    private var results: [Article] {
        let matches = store.liked.filter { article in
            searchText.isEmpty || article.title.localizedStandardContains(searchText)
        }
        switch sortOrder {
        case .recent:
            return matches
        case .shortest:
            return matches.sorted { $0.durationSeconds < $1.durationSeconds }
        case .title:
            return matches.sorted { $0.title < $1.title }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if results.isEmpty {
                        ContentUnavailableView(
                            searchText.isEmpty ? "No liked articles" : "No results",
                            systemImage: "heart",
                            description: Text(searchText.isEmpty ? "Tap the heart on an article to save it here." : "Try a different search.")
                        )
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(results) { article in
                                HStack {
                                    NavigationLink(value: article) {
                                        LikedArticleRow(article: article)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        selectedArticle = article
                                    } label: {
                                        Image(systemName: "ellipsis")
                                            .frame(width: 44, height: 44)
                                    }
                                    .foregroundStyle(Color.neonOrange)
                                    .accessibilityLabel("More options")
                                }
                                .padding(.vertical, 16)
                                TodaySectionDivider()
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .navigationTitle("Liked")
            // Match Search: keep the large title and an always-visible search bar below it.
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search liked articles")
            .voidScreen()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Sort by", selection: $sortOrder) {
                            ForEach(LikedSort.allCases) { sort in
                                Text(sort.rawValue).tag(sort)
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease")
                    }
                    .accessibilityLabel("Sort")
                }
            }
            // Autoplay follows the Liked list in its current search and sort order.
            .navigationDestination(for: Article.self) { article in
                ArticlePlaybackQueueView(article: article, queue: results)
            }
            .sheet(item: $selectedArticle) { article in
                ArticleActionSheet(article: article)
                    // .large lets the sheet grow when larger Dynamic Type sizes need more room.
                    .presentationDetents([.height(340), .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}

struct LikedArticleRow: View {
    let article: Article
    private let imageWidth: CGFloat = 88

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ArticleImage(article: article)
                .frame(width: imageWidth, height: imageWidth)
                .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 8) {
                PublisherBadge(article: article)
                Text(article.title)
                    .font(.subheadline.bold())
                    .lineLimit(3, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                ArticleByline(article: article)
                    .font(.caption)
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
    }
}

// Screens 4 & 5 • Action menu, which turns into the delete confirmation.
struct ArticleActionSheet: View {
    @Environment(NewsStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let article: Article
    @State private var isConfirmingDelete = false

    var body: some View {
        VStack(spacing: 16) {
            if isConfirmingDelete {
                deleteConfirmation
            } else {
                actionMenu
            }
        }
        .padding(24)
        .environment(\.colorScheme, .dark)
    }

    private var actionMenu: some View {
        VStack(alignment: .leading, spacing: 20) {
            ArticleRow(article: article)
                .padding(8)
            TodaySectionDivider()

            // Full-width rows with at least a 44pt tap target, per the HIG.
            ShareLink(item: article.title) {
                Label("Share", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
            }

            // Destructive actions are marked with the destructive role and shown in red.
            Button(role: .destructive) {
                withAnimation {
                    isConfirmingDelete = true
                }
            } label: {
                Label("Remove from Liked", systemImage: "trash")
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
            }

            Button("Cancel", role: .cancel) {
                dismiss()
            }
            .buttonStyle(PillButtonStyle())
        }
        .font(.body.weight(.medium))
        .foregroundStyle(Color.cream)
    }

    private var deleteConfirmation: some View {
        VStack(spacing: 12) {
            Image(systemName: "trash")
                .font(.title3)
                .frame(width: 48, height: 48)
                .foregroundStyle(.white)
                .background(Color.electric, in: Circle())
                .accessibilityHidden(true)

            Text("Remove this article?")
                .font(.title3.bold())

            Text("“\(article.title)” will be removed from your Liked articles.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Remove", role: .destructive) {
                store.removeFromLiked(article)
                dismiss()
            }
            .buttonStyle(PillButtonStyle(background: .white, foreground: .red))

            Button("Cancel", role: .cancel) {
                dismiss()
            }
            .buttonStyle(PillButtonStyle())
        }
    }
}

#Preview {
    let store = NewsStore()
    LikedView()
        .environment(store)
        .environment(PlaybackManager(store: store))
}
