//
//  SearchBiew.swift
//  TeamSIXTEEN
//
//  Created by Sara on 8/12/2026.
//

import SwiftUI

// MARK: - Search and category browsing
// Search text searches the shared articles. With an empty search field, category
// tiles offer another way to find articles without typing.
struct SearchView: View {
    @Environment(NewsStore.self) private var store
    @State private var searchText = ""

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var results: [Article] {
        store.articles.filter { article in
            ([article.title, article.category, article.desk] + article.tags + article.keyPoints)
                .contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if query.isEmpty {
                    CategoryGrid(categories: store.categories)
                } else {
                    SearchResultsList(articles: results)
                }
            }
            .navigationTitle("Search")
            // Keep the large title like Profile; otherwise the search bar collapses it to a small inline title.
            .navigationBarTitleDisplayMode(.large)
            // Typing changes the grid into matching article results.
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search articles")
            .voidScreen()
        }
    }
}

// MARK: - Category tiles
// Build tiles from the store's categories so new categories appear automatically.
// The adaptive grid can use more columns on wider screens and fewer at large sizes.
private struct CategoryGrid: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let categories: [String]

    private var columns: [GridItem] {
        let minimumWidth: CGFloat = dynamicTypeSize.isAccessibilitySize ? 280 : 145
        return [GridItem(.adaptive(minimum: minimumWidth), spacing: 16)]
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Array(categories.enumerated()), id: \.offset) { index, category in
                    NavigationLink {
                        CategoryArticlesView(category: category)
                    } label: {
                        CategoryTile(category: category, index: index)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

private struct CategoryTile: View {
    let category: String
    let index: Int

    private let palette: [Color] = [
        Color(hex: 0x3D2C96),
        Color(hex: 0x65269A),
        Color(hex: 0x8C3086)
    ]

    private var backgroundColor: Color {
        palette[index % palette.count]
    }

    private var imageName: String {
        switch category {
        case "Entertainment", "Gaming & Entertainment": "cat_entertainment"
        case "Science", "Science & Space", "Astronomy": "cat_science"
        case "Space": "cat_space"
        case "Environment": "cat_environment"
        case "Technology", "AI & Technology": "cat_technology"
        case "Cybersecurity": "cat_cybersecurity"
        case "Business & Economy": "cat_business"
        case "Gaming": "cat_gaming"
        case "Politics & Policy": "cat_politics"
        default: ""
        }
    }

    private var fallbackSymbol: String {
        switch category {
        case "Entertainment": "play.rectangle"
        case "Science": "flask"
        case "Space": "moon.stars"
        case "Environment": "leaf"
        case "Technology", "AI & Technology": "cpu"
        case "Cybersecurity": "lock.shield"
        case "Business & Economy": "chart.line.uptrend.xyaxis"
        case "Gaming": "gamecontroller"
        case "Politics & Policy": "building.columns"
        default: "newspaper"
        }
    }

    private var imageGlowColor: Color {
        switch category {
        case "Entertainment": Color(hex: 0xE88ACB)
        case "Science": Color(hex: 0x78D8F2)
        case "Space": Color(hex: 0x9AABFF)
        case "Environment": Color(hex: 0x8FE1A2)
        case "Technology": Color(hex: 0x76B9FF)
        case "Cybersecurity": Color(hex: 0x71E4D0)
        case "Business & Economy": Color(hex: 0xA8D98B)
        case "Gaming": Color(hex: 0xC69BFF)
        case "Politics & Policy": Color(hex: 0xF09A9A)
        default: Color(hex: 0x9AABFF)
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(backgroundColor)

                (UIImage(named: imageName) == nil ? Image(systemName: fallbackSymbol) : Image(imageName))
                    .resizable()
                    .scaledToFit()
                    .frame(width: artworkSize(for: geometry.size), height: artworkSize(for: geometry.size))
                    .rotationEffect(.degrees(-12))
                    // A visible colored edge and a wider bloom give the artwork stronger separation.
                    .shadow(color: imageGlowColor.opacity(0.95), radius: 3)
                    .shadow(color: imageGlowColor.opacity(0.75), radius: 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 10)
                    .padding(.bottom, 8)
                    .accessibilityHidden(true)

                Text(category)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.cream)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, 14)
                    .padding(.top, 14)
                    .padding(.trailing, max(geometry.size.width * 0.42, 62))
                    .padding(.bottom, 8)
            }
            .frame(height: 110)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.neonOrange, lineWidth: 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .frame(height: 110)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category)
        .accessibilityHint("Browse articles in this category")
    }

    private func artworkSize(for size: CGSize) -> CGFloat {
        size.width < 190 ? 68 : 76
    }
}

// MARK: - Category articles
// Selecting a tile opens the articles in that category. The list reads the shared
// store so likes and article changes stay in sync with the rest of the app.
private struct CategoryArticlesView: View {
    @Environment(NewsStore.self) private var store
    let category: String

    private var articles: [Article] {
        store.articles.filter { $0.category == category }
    }

    var body: some View {
        SearchResultsList(articles: articles, usesCategoryLayout: true)
            .navigationTitle(category)
            .voidScreen()
    }
}

// MARK: - Article results
// Both text search and category browsing use the same rows and playback queue.
// Autoplay stays within whichever list the listener opened.
private struct SearchResultsList: View {
    let articles: [Article]
    var usesCategoryLayout = false

    var body: some View {
        if articles.isEmpty {
            ContentUnavailableView(
                "No articles found",
                systemImage: "magnifyingglass",
                description: Text("Try another search.")
            )
        } else {
            List(articles) { article in
                VStack(spacing: 12) {
                    NavigationLink {
                        ArticlePlaybackQueueView(article: article, queue: articles)
                    } label: {
                        HStack {
                            if usesCategoryLayout {
                                LikedArticleRow(article: article)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Color.neonOrange)
                                    .accessibilityHidden(true)
                            } else {
                                SearchArticleRow(article: article)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .navigationLinkIndicatorVisibility(usesCategoryLayout ? .hidden : .automatic)

                    if article.id != articles.last?.id {
                        TodaySectionDivider()
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }
}

// MARK: - One result row
private struct SearchArticleRow: View {
    let article: Article

    var body: some View {
        HStack(spacing: 12) {
            ArticleImage(article: article)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 5) {
                PublisherBadge(article: article)
                Text(article.category)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.neonOrange)
                Text(article.title)
                    .font(.subheadline.bold())
                    .lineLimit(3, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                Text(article.date)
                    .font(.caption)
                    .foregroundStyle(.white)
            }
        }
        .padding(.vertical, 4)
    }
}


