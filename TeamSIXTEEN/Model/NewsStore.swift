//
//  NewsStore.swift
//  TeamSIXTEEN
//
//  Created by Sara on 3/12/2026.
//

import Foundation
import Observation

// A store holds MANY things, plus the actions we can do to them.
// Every screen shares this one store, so liking an article updates everywhere.
@Observable
class NewsStore {
    // MARK: Shared article collection
    // Start with the hand-written Today samples, then append imported records.
    // Keeping both in one observable collection means Search and Liked can see
    // the same article and its current like state. Imported records use .search,
    // so the Today filters below do not place them in the curated feed.
    // This is in-memory state: likes are not currently saved across app launches.
    var articles: [Article]

    // Persist a stable source-based key because Article.id is regenerated on launch.
    private var mostRecentArticleKey: String? = UserDefaults.standard.string(forKey: "mostRecentArticleKey")

    init() {
        let positions = UserDefaults.standard.dictionary(forKey: "articleListeningPositions") as? [String: Int] ?? [:]
        articles = (articleSamples + SearchArticleData.load()).map { article in
            var restored = article
            restored.listenedSeconds = max(0, positions[Self.articleKey(article)] ?? article.listenedSeconds)
            return restored
        }
    }

    private static func articleKey(_ article: Article) -> String {
        article.originalURL?.absoluteString ?? "\(article.desk)|\(article.title)"
    }

    // Called when an article opens, including when the queue advances.
    func markRecentlyOpened(_ article: Article) {
        let key = Self.articleKey(article)
        mostRecentArticleKey = key
        UserDefaults.standard.set(key, forKey: "mostRecentArticleKey")
    }

    // MARK: Profile preferences and listening history
    // Interests and listening statistics are saved locally between app launches.
    var preferredCategories: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "preferredCategories") ?? []) {
        didSet { UserDefaults.standard.set(Array(preferredCategories), forKey: "preferredCategories") }
    }
    var listeningByCategory: [String: Double] = (UserDefaults.standard.dictionary(forKey: "listeningByCategory") as? [String: Double]) ?? [:] {
        didSet { UserDefaults.standard.set(listeningByCategory, forKey: "listeningByCategory") }
    }

    var categories: [String] { Array(Set(articles.map(\.category))).sorted() }

    func togglePreferredCategory(_ category: String) {
        if preferredCategories.contains(category) {
            preferredCategories.remove(category)
        } else {
            preferredCategories.insert(category)
        }
    }

    // Add only time actually spent playing; seeking and pausing do not count.
    func recordListening(category: String, seconds: Double) {
        guard seconds > 0 else { return }
        listeningByCategory[category, default: 0] += seconds
    }

    // Sections for the Today screen
    var featured: Article? { articles.first { $0.section == .featured } }
    // Show the original listening article until a recent article is available.
    // If a saved article is no longer in the dataset, fall back to the default.
    var continueListening: Article? {
        if let key = mostRecentArticleKey,
           let recent = articles.first(where: { Self.articleKey($0) == key }) {
            return recent
        }
        return articles.first { $0.section == .listening }
    }
    // MARK: Personalised recommendations
    // Match the categories explicitly chosen in Profile. Round-robin between
    // interests so a category with many articles does not crowd out the others.
    var hasPersonalisedArticles: Bool {
        articles.contains { preferredCategories.contains($0.category) }
    }

    var forYou: [Article] {
        guard hasPersonalisedArticles else {
            return articles.filter { $0.section == .forYou }
        }
        let featuredAudioFiles = ["starship_catch.mp3", "december_sky.mp3"]
        var result = featuredAudioFiles.compactMap { fileName in
            articles.first { $0.audioFileName == fileName }
        }
        let pinnedIDs = Set(result.map(\.id))
        let groups = preferredCategories.sorted().map { category in
            articles.filter { $0.category == category && !pinnedIDs.contains($0.id) }
        }
        let maximumCount = groups.map(\.count).max() ?? 0
        for index in 0..<maximumCount {
            for group in groups where index < group.count {
                result.append(group[index])
                if result.count == 20 { return result }
            }
        }
        return result
    }
    var trending: [Article] { articles.filter { $0.section == .trending } }

    // Articles for the Liked screen
    var liked: [Article] { articles.filter { $0.isLiked } }

    func isLiked(_ article: Article) -> Bool {
        articles.first { $0.id == article.id }?.isLiked ?? false
    }

    func toggleLike(_ article: Article) {
        if let index = articles.firstIndex(where: { $0.id == article.id }) {
            articles[index].isLiked.toggle()
        }
    }

    func removeFromLiked(_ article: Article) {
        if let index = articles.firstIndex(where: { $0.id == article.id }) {
            articles[index].isLiked = false
        }
    }
    
    func updateListeningPosition(_ article: Article, seconds: Int) {
        guard let index = articles.firstIndex(where: { $0.id == article.id }) else {
            return
        }

        let position = max(0, seconds)
        guard articles[index].listenedSeconds != position else { return }
        articles[index].listenedSeconds = position
        var positions = UserDefaults.standard.dictionary(forKey: "articleListeningPositions") as? [String: Int] ?? [:]
        positions[Self.articleKey(article)] = position
        UserDefaults.standard.set(positions, forKey: "articleListeningPositions")
    }
}
