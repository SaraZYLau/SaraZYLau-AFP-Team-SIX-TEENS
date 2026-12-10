//
//  TodayView.swift
//  TeamSIXTEEN
//
//  Created by Sara on 3/12/2026.
//

import SwiftUI

// Screen 1 • Today

private enum TodayColors {
    static let background = Color(red: 0.07, green: 0.04, blue: 0.30)
    static let purple = Color(red: 0.27, green: 0.08, blue: 0.98)
    static let orange = Color(red: 1.0, green: 0.31, blue: 0.06)
    static let muted = Color(red: 0.70, green: 0.68, blue: 0.78)
    static let white = Color(red: 1.00, green: 1.00, blue: 1.00)
}

struct TodayView: View {
    @Environment(NewsStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var onChooseInterests: () -> Void = {}

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header

                    if let audio = store.continueListening {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Jump back in")
                                .font(.title2.bold())
                                .padding(.bottom, 8)
                            NavigationLink(value: audio) {
                                ContinueListeningCard(article: audio)
                            }
                            .buttonStyle(.plain)
                        }

                        TodaySectionDivider()
                    }

                    if let featured = store.featured {
                        NavigationLink(value: featured) {
                            FeaturedCard(article: featured)
                        }
                        .buttonStyle(.plain)

                        TodaySectionDivider()
                    }

                    newsForYou
                        .padding(.bottom, -12)

                    TodaySectionDivider()

                    trending

                    TodaySectionDivider()

                    Text("You're all caught up")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 40)
            }
            .voidScreen()
            .navigationTitle("Your world, your pace.")
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: Article.self) { article in
                ArticlePlaybackQueueView(article: article, queue: feed)
            }
        }
    }

    private var header: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            let glow = 0.3
            Text("Your world, your pace.")
                .font(.largeTitle.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(LinearGradient(
                    colors: [.neonOrange, Color(red: 1, green: 0.36, blue: 0.62), Color(red: 0.62, green: 0.45, blue: 1), .neonOrange],
                    startPoint: .leading,
                    endPoint: .trailing
                ))
                .shadow(color: Color.neonOrange.opacity(0.25 + glow * 0.5), radius: 5 + glow * 10)
                .shadow(color: Color(red: 0.7, green: 0.35, blue: 1).opacity(0.2 + glow * 0.3), radius: 16)
                .accessibilityAddTraits(.isHeader)
        }
    }

    // Every article on Today, top to bottom, so autoplay follows the feed.
    private var feed: [Article] {
        [store.continueListening, store.featured].compactMap { $0 } + store.forYou + store.trending
    }

    private var newsForYou: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("News for you")
                .font(.title2.bold())
                .padding(.bottom, 8)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(store.forYou) { article in
                        NavigationLink(value: article) {
                            VStack(alignment: .leading, spacing: 10) {
                                ArticleImage(article: article, symbolFont: .largeTitle)
                                    .frame(width: 190, height: 120)
                                    .overlay(alignment: .topLeading) {
                                        PublisherBadge(article: article)
                                            .padding(8)
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                Text(article.title)
                                    .font(.subheadline.bold())
                                    .lineLimit(3, reservesSpace: true)
                                    .multilineTextAlignment(.leading)
                                ArticleByline(article: article)
                                    .font(.caption)
                                    .lineLimit(2)
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 190, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var trending: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Trending today")
                    .font(.title2.bold())
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundStyle(Color.neonOrange)
                    .symbolEffect(.breathe.pulse, options: .repeating, isActive: !reduceMotion)
                    .accessibilityHidden(true)
            }
            .padding(.bottom, 8)
            ForEach(Array(store.trending.enumerated()), id: \.element.id) { index, article in
                NavigationLink(value: article) {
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
                    .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
                    .padding(.vertical, 12)
                    .padding(.leading, 116)
                    .padding(.trailing, 42)
                    .background(alignment: .leading) {
                        GeometryReader { geometry in
                            ArticleImage(article: article)
                                .frame(width: 104, height: geometry.size.height)
                                .clipped()
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        Text("\(index + 1)")
                            .font(.caption.bold())
                            .frame(width: 26, height: 26)
                            .foregroundStyle(Color.void)
                            .background(Color.neonOrange, in: Circle())
                            .phaseAnimator(reduceMotion ? [false] : [false, true]) { badge, phase in
                                badge.scaleEffect(phase ? 1.08 : 1)
                            } animation: { _ in
                                .easeInOut(duration: 1.5)
                            }
                            .padding(10)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
                }
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient.trending)
                        .overlay { //outline of the cards
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.cardOutline, lineWidth: 1)
                        }
                        .shadow(color: Color(red: 0.54, green: 0.18, blue: 0.75).opacity(0.3), radius: 9)
                }
                
                .buttonStyle(.plain)
                .scrollTransition(axis: .vertical) { [reduceMotion] content, phase in
                    content
                        .opacity(reduceMotion || phase.isIdentity ? 1 : 0.7)
                        .scaleEffect(reduceMotion || phase.isIdentity ? 1 : 0.97)
                }
            }
        }
    }
}

// The dark audio card at the top of Today.
struct ContinueListeningCard: View {
    @Environment(PlaybackManager.self) private var player
    let article: Article

    private var progress: Double {
        let isCurrent = player.article?.id == article.id
        let position = isCurrent ? player.position : Double(article.listenedSeconds)
        let duration = isCurrent ? player.duration : Double(article.playbackDurationSeconds)
        return min(max(position / max(duration, 1), 0), 1)
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(article.title)
                    .font(.subheadline.bold())
                    .multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    CompactWaveform(progress: progress)
                        .frame(height: 24)
                        .accessibilityHidden(true)
                    Label(article.timeLeftLabel, systemImage: "clock")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                        .fixedSize()
                }
            }

            Image(systemName: "play.fill")
                .foregroundStyle(.black)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(colors: [Color(red: 1, green: 0.72, blue: 0.36), Color(red: 1, green: 0.32, blue: 0.28)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Circle()
                )
        }
        .foregroundStyle(.white)
        .padding(.vertical, 16)
        .padding(.trailing, 16)
        .padding(.leading, 100)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient.listening)
                .overlay(alignment: .leading) {
                    GeometryReader { geometry in
                        ArticleImage(article: article)
                            .frame(width: 88, height: geometry.size.height)
                            .clipped()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

struct CompactWaveform: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: Double
    private let heights: [CGFloat] = [7, 12, 17, 10, 15, 20, 11, 16, 8, 14, 19, 10]

    var body: some View {
        GeometryReader { geometry in
            let count = max(1, Int(geometry.size.width / 6))
            HStack(spacing: 3) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule()
                        .fill(Double(index) / Double(count) < progress ? Color.neonOrange : Color.white.opacity(0.35))
                        .frame(width: 2, height: heights[index % heights.count])
                        .phaseAnimator(reduceMotion ? [false] : [false, true]) { bar, phase in
                            bar.scaleEffect(y: phase == (index % 2 == 0) ? 0.75 : 1)
                        } animation: { _ in
                            .easeInOut(duration: 0.9)
                        }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}
    
// The big story with the large picture.
struct FeaturedCard: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Don't miss out")
                .font(.title2.bold())
            ArticleImage(article: article, symbolFont: .system(size: 56))
                .frame(height: 180)
                .overlay(alignment: .top) {
                    HStack {
                        PublisherBadge(article: article)
                        Spacer()
                    }
                    .padding(10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Text(article.title)
                .font(.title3.bold())
                .multilineTextAlignment(.leading)
            ArticleByline(article: article)
                .font(.caption)
                .foregroundStyle(.white)
        }
    }
}

private struct TodayBadge: View {
    let text: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
            Text(text)
        }
            .font(.caption2.bold())
            .foregroundStyle(.black)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Color.neonOrange, in: Capsule())
    }
}

// Image of Article
//struct ArticleImage: View {
//    let article: Article
//    var symbolFont: Font = .largeTitle
//
//    var body: some View {
//        Color(red: 0.87, green: 0.90, blue: 0.86)
//            .overlay {
//                if let url = article.imageURL {
//                    AsyncImage(url: url) { phase in
//                        switch phase {
//                        case .success(let image):
//                            image
//                                .resizable()
//                                .scaledToFill()
//                        case .failure:
//                            symbolView
//                        default:
//                            ProgressView()
//                        }
//                    }
//                } else {
//                    symbolView
//                }
//            }
//            .clipped()
//    }
//
//    private var symbolView: some View {
//        Image(systemName: article.symbol)
//            .font(symbolFont)
//            .foregroundStyle(Color.ink)
//    }
//}

#Preview {
    let store = NewsStore()
    TodayView()
        .environment(store)
        .environment(PlaybackManager(store: store))
}
