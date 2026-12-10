//
//  Theme.swift
//  TeamSIXTEEN
//
//  Created by Sara on 3/12/2026.
//

import SwiftUI

// Colors picked from the design ("Void, warmth and one signal") so every screen feels the same.
extension Color {
    // Creates a color from a hex value like 0x120A4F.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static let void = Color(hex: 0x120A4F)        // Screen background
    static let electric = Color(hex: 0x3D1CF5)    // Cards, audio player, toast
    static let surface = Color(hex: 0x36322E)     // Sheets
    static let raised = Color(hex: 0x45403A)      // Search field, tiles
    static let warmGrey = Color(hex: 0xC8BFB3)    // Highlights, active tab, ranking numbers
    static let neonOrange = Color(hex: 0xFF5F1F)  // The signal: play, delete, progress, bullets
    static let cream = Color(hex: 0xF4F1EC)       // Text and light buttons
    static let muted = Color(hex: 0x9A948B)       // Secondary text
    static let ink = Color(hex: 0x1C1A17)         // Dark icons on light backgrounds
    static let cardOutline = Color(red: 1, green: 0.65, blue: 0.42).opacity(0.35)  // Faint peach outline on Trending today cards
}

// The purple gradient from the Continue listening card, shared by the cards, audio player and buttons.
extension LinearGradient {
    static let listening = LinearGradient(
        colors: [
            Color(red: 0.22, green: 0.17, blue: 0.62),
            Color(red: 0.42, green: 0.16, blue: 0.66),
            Color(red: 0.59, green: 0.20, blue: 0.52)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing)

    // The plum-to-indigo gradient on the Trending today cards.
    static let trending = LinearGradient(
        colors: [
            Color(red: 0.48, green: 0.22, blue: 0.48),
            Color(red: 0.28, green: 0.23, blue: 0.48),
            Color(red: 0.14, green: 0.08, blue: 0.35)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing)
}

// The HIG minimum size for anything you can tap.
let minimumTapTarget: CGFloat = 44

extension View {
    // Puts a screen on the Void background with light text. Each screen applies this itself,
    // so the text is light even when the screen is shown on its own (e.g. in a preview).
    func voidScreen() -> some View {
        self
            .containerBackground(Color.void, for: .navigation)
            .environment(\.colorScheme, .dark)
    }
}

// The big rounded buttons ("Saved to Liked", "Delete", "Cancel").
struct PillButtonStyle: ButtonStyle {
    var background: Color = .cream
    var foreground: Color = .black

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(background, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// A picture for an article. Loads the photo from imageURL, and falls back to the
// gradient + SF Symbol while it's loading, if it fails, or if there's no URL.
struct ArticleImage: View {
    let article: Article
    var symbolFont: Font = .title2

    var body: some View {
        placeholder
            .overlay {
                if let url = article.imageURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            EmptyView()          // keep showing the placeholder (symbol) - if the image is not working
                        default:
                            ProgressView()       // still loading
                        }
                    }
                }
            }
            .clipped()
    }

    // The old gradient/symbol look, now used as the background and fallback.
    private var placeholder: some View {
        ZStack {
            if article.isAudio {
                Color.raised
            } else {
                LinearGradient(
                    colors: [.black, Color(red: 0.13, green: 0.27, blue: 0.5), Color(red: 0.75, green: 0.83, blue: 0.92)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            Image(systemName: article.symbol)
                .font(symbolFont)
                .foregroundStyle(article.isAudio ? Color.warmGrey : .white)
        }
    }
}

struct TodaySectionDivider: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            line
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 1, green: 0.75, blue: 0.45))
                .frame(width: 7, height: 7)
                .rotationEffect(.degrees(45))
                .shadow(color: .neonOrange.opacity(0.9), radius: 5)
            line.rotationEffect(.degrees(180))
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    private var line: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            let progress = reduceMotion ? 0.5 : (sin(timeline.date.timeIntervalSinceReferenceDate * 1.2) + 1) / 2
            GeometryReader { geometry in
                Rectangle()
                    .fill(LinearGradient(
                        colors: [.clear, Color(red: 0.75, green: 0.25, blue: 0.95), .neonOrange],
                        startPoint: .leading,
                        endPoint: .trailing
                    ))
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(LinearGradient(
                                colors: [.clear, Color(red: 1, green: 0.85, blue: 0.55), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            .frame(width: geometry.size.width * 0.4)
                            .offset(x: (geometry.size.width * 1.4 * progress) - geometry.size.width * 0.4)
                    }
                    .clipped()
            }
        }
        .frame(height: 1.5)
        .shadow(color: .neonOrange.opacity(0.65), radius: 5)
    }
}

// The small coloured label above a headline, e.g. "HOUSING".
struct CategoryTag: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(.black)
            .background(Color.neonOrange, in: Capsule())
    }
}

struct PublisherBadge: View {
    let article: Article
    var width: CGFloat? = nil

    private var logoName: String? {
        switch article.desk.lowercased() {
        case "abc news": "PublisherABCNew"
        case "bbc news", "the bbc": "PublisherBBC"
        case "nine", "9 news": "PublisherNine"
        case "sbs news", "sbs news / the conversation": "PublisherSBS"
        case "scientific american": "PublisherScientificAmerican"
        case "the jerusalem post": "PublisherJerusalemPost"
        case "the conversation": "PublisherConversation"
        case "cnn": "PublisherCNN"
        case "dev community": "PublisherDevCommunity"
        case "hackernoon": "PublisherHackernoon"
        case "xda-developers": "PublisherXDA"
        case "the guardian": "PublisherGuardian"
        default: nil
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            if let logoName {
                if logoName == "PublisherABCNew" {
                    Color.black
                        .mask {
                            Image(logoName)
                                .resizable()
                                .scaledToFit()
                                .colorInvert()
                                .luminanceToAlpha()
                        }
                        .frame(width: 19, height: 14)
                        .accessibilityHidden(true)
                } else {
                    Image(logoName)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 34, maxHeight: 14)
                        .accessibilityHidden(true)
                }
            }

            if logoName == nil {
                Text(article.desk)
                    .lineLimit(1)
            }
        }
        .accessibilityLabel(article.desk)
        .font(.caption2.bold())
        .foregroundStyle(.black)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .frame(width: width)
        .background(Color.neonOrange, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

struct ArticleByline: View {
    let article: Article
    var body: some View {
        Label(Article.formatDuration(article.playbackDurationSeconds), systemImage: "clock")
            .labelStyle(.titleAndIcon)
            .fixedSize()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// One row in a list: thumbnail, title and byline.
struct ArticleRow: View {
    let article: Article

    var body: some View {
        HStack(spacing: 12) {
            ArticleImage(article: article)
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 4) {
                PublisherBadge(article: article)
                Text(article.title)
                    .font(.subheadline.bold())
                    .lineLimit(3, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                ArticleByline(article: article)
                    .font(.caption)
                    .foregroundStyle(.white)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

