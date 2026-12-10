//
//  FeaturedStory.swift
//  FeaturedStory
//
//  Created by Sara on 8/12/2026.
//

import WidgetKit
import SwiftUI
import UIKit

// The widget runs separately from the app, so it can't see articleSamples or the mp3 files.
// This is a copy of the featured article from Article.swift. Update both together.
struct FeaturedArticle {
    var title: String
    var desk: String
    var category: String
    var symbol: String
    var durationLabel: String
    var imageURL: URL?

    static let today = FeaturedArticle(
        title: "Taylor Swift beaten out as top streaming artist in Australia for 2026",
        desk: "Nine",
        category: "Entertainment",
        symbol: "music.note",
        durationLabel: "1 min 7 sec",     // Length of taylor_swift_spotify.mp3
        imageURL: URL(string: "https://static.ffx.io/images/$zoom_0.2945%2C$multiply_3%2C$ratio_1.5%2C$width_756%2C$x_387%2C$y_101/t_crop_custom/c_scale%2Cw_1240%2Cq_52%2Cf_auto/80790ebbbee638b0dc8d9faf676adea8b15351f8")
    )

    // Widgets can't use AsyncImage, so the photo is downloaded before the widget is drawn.
    // It's shrunk first because widgets have a small memory limit.
    func loadImage() async -> UIImage? {
        guard let imageURL,
              let (data, _) = try? await URLSession.shared.data(from: imageURL),
              let image = UIImage(data: data) else { return nil }
        return await image.byPreparingThumbnail(ofSize: CGSize(width: 300, height: 300 * image.size.height / image.size.width))
    }
}

// The widget can't see Theme.swift either, so these match the app's colors.
private extension Color {
    static let neonOrange = Color(red: 1, green: 0x5F / 255, blue: 0x1F / 255)
    static let cream = Color(red: 0xF4 / 255, green: 0xF1 / 255, blue: 0xEC / 255)
}

// The purple gradient from the Continue listening card.
private let listeningGradient = LinearGradient(
    colors: [
        Color(red: 0.22, green: 0.17, blue: 0.62),
        Color(red: 0.42, green: 0.16, blue: 0.66),
        Color(red: 0.59, green: 0.20, blue: 0.52)],
    startPoint: .topLeading,
    endPoint: .bottomTrailing)

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> FeaturedEntry {
        FeaturedEntry(date: .now, article: .today)
    }

    func getSnapshot(in context: Context, completion: @escaping (FeaturedEntry) -> ()) {
        Task {
            let article = FeaturedArticle.today
            completion(FeaturedEntry(date: .now, article: article, image: await article.loadImage()))
        }
    }

    // The featured story doesn't change on its own, so one entry is enough.
    // Ask again in an hour in case it has changed.
    func getTimeline(in context: Context, completion: @escaping (Timeline<FeaturedEntry>) -> ()) {
        Task {
            let article = FeaturedArticle.today
            let entry = FeaturedEntry(date: .now, article: article, image: await article.loadImage())
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        }
    }
}

struct FeaturedEntry: TimelineEntry {
    let date: Date
    let article: FeaturedArticle
    var image: UIImage? = nil     // nil until downloaded, or if the download failed
}

struct FeaturedStoryEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) private var family

    private var article: FeaturedArticle { entry.article }

    var body: some View {
        switch family {
        case .systemMedium:
            // The photo fills the full height, and the text spans the same height,
            // so the top and bottom edges of both columns line up.
            GeometryReader { proxy in
                HStack(spacing: 16) {
                    imageTile(size: proxy.size.height)
                    details(titleLines: 3, pinBylineToBottom: true)
                }
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                imageTile(size: 34)
                Spacer(minLength: 0)
                details(titleLines: 3, titleFont: .footnote.bold())
            }
        }
    }

    // The article's photo in a rounded square, or the category icon if there's no photo.
    private func imageTile(size: CGFloat) -> some View {
        // The photo sits in an overlay so its full size can't push the text around.
        Color.neonOrange
            .frame(width: size, height: size)
            .overlay {
                if let image = entry.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: article.symbol)
                        .font(.system(size: size * 0.45, weight: .semibold))
                        .foregroundStyle(.black)
                }
            }
        .clipShape(RoundedRectangle(cornerRadius: min(size * 0.25, 16)))
        .accessibilityHidden(true)
    }

    private func details(titleLines: Int, titleFont: Font = .subheadline.bold(),
                         pinBylineToBottom: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(article.category.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(Color.neonOrange)
            Text(article.title)
                .font(titleFont)
                .foregroundStyle(Color.cream)
                .lineLimit(titleLines)
                .minimumScaleFactor(0.85)
            if pinBylineToBottom {
                Spacer(minLength: 0)
            }
            Label {
                Text("\(article.desk) · \(article.durationLabel)")
            } icon: {
                Image(systemName: "headphones")
            }
            .font(.caption2)
            .foregroundStyle(Color.cream.opacity(0.75))
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: pinBylineToBottom ? .infinity : nil, alignment: .leading)
    }
}

struct FeaturedStory: Widget {
    let kind: String = "FeaturedStory"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            FeaturedStoryEntryView(entry: entry)
                .containerBackground(listeningGradient, for: .widget)
        }
        .configurationDisplayName("Featured Story")
        .description("Today's top story. Tap to open it in the app.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    FeaturedStory()
} timeline: {
    FeaturedEntry(date: .now, article: .today)
}

#Preview(as: .systemMedium) {
    FeaturedStory()
} timeline: {
    FeaturedEntry(date: .now, article: .today)
}
