//
//  Article.swift
//  TeamSIXTEEN
//
//  Created by Sara on 3/12/2026.
//

import Foundation
import AVFoundation

// TUESDAY • DATA MODEL
// Test push to github

// A model describes ONE thing. Properties describe what we know about it.
struct Article: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var author: String
    
    var desk: String
    var date: String
    var durationSeconds: Int { AudioLength.seconds(for: audioFileName) }
    var category: String
    var symbol: String
    var section: FeedSection
    var keyPoints: [String] = []
    var originalURL: URL? = nil
    var imageURL: URL? = nil
    var via: String? = nil
    var isAudio: Bool = false
    var listenedSeconds: Int = 0
    var isLiked: Bool = false
    var audioFileName: String? = nil
    // MARK: Imported search article fields
    // Defaults keep the existing hand-written Article initializers working.
    // Search uses summary and tags; the detail screen also displays the summary.
    var summary: String = ""
    var tags: [String] = []
    // The supplied script is spoken by the device when there is no recorded file.
    var audioScript: String = ""
    var estimatedSpeechDuration: Int = 0


    var durationLabel: String { Article.format(durationSeconds) }

    var timeLeftLabel: String { Article.format(max(0, durationSeconds - listenedSeconds)) + " left" }

    // Narrated articles use estimated duration; recordings use their real length.
    var playbackDurationSeconds: Int {
        if audioFileName != nil { return durationSeconds }
        if estimatedSpeechDuration > 0 { return estimatedSpeechDuration }
        let words = audioScript.split(whereSeparator: \.isWhitespace).count
        return max(1, Int(Double(words) / 150 * 60))
    }

    static func formatDuration(_ seconds: Int) -> String { format(seconds) }

    private static func format(_ s: Int) -> String {
        if s < 60 { return "\(s) sec" }
        return s % 60 == 0 ? "\(s / 60) min" : "\(s / 60) min \(s % 60) sec"
    }

    var byline: String { "By \(author) · \(desk) · \(durationLabel)" }
    var shortByline: String { "By \(author) · \(durationLabel)" }
    var minutesLeft: Int { max(0, durationSeconds - listenedSeconds) / 60 }
}

/// Reads the real length of an audio file from the app bundle (and remembers it).
enum AudioLength {
    private static let cache = NSCache<NSString, NSNumber>()

    static func seconds(for fileName: String?) -> Int {
        guard let fileName else { return 0 }
        if let cached = cache.object(forKey: fileName as NSString) { return cached.intValue }

        guard let url = find(fileName),
              let player = try? AVAudioPlayer(contentsOf: url) else { return 0 }

        let seconds = Int(player.duration.rounded())
        cache.setObject(NSNumber(value: seconds), forKey: fileName as NSString)
        return seconds
    }

    private static func find(_ fileName: String) -> URL? {
        guard let files = FileManager.default.enumerator(at: Bundle.main.bundleURL,
                                                         includingPropertiesForKeys: nil) else { return nil }
        for case let url as URL in files where url.lastPathComponent == fileName {
            return url
        }
        return nil
    }
}

// Identifies Today sections; search articles are kept out of those sections.
enum FeedSection {
    // Imported articles are searchable without being placed in a Today section.
    case search
    case featured
    case listening
    case forYou
    case trending
}



let articleSamples: [Article] = [

    // Section: Featured Hero Article
    Article(
        title: "Taylor Swift beaten out as top streaming artist in Australia for 2026",
        author: "Karishma Sarkari",
        desk: "9 News", date: "3 Dec",
        category: "Entertainment", symbol: "music.note", section: .featured,
        keyPoints: [
            "Drake is Spotify Australia's top artist for 2026, with Swift second",
            "Swift also missed the top spot globally on Spotify, finishing third",
            "Olivia Dean took both the top song and top album in Australia",
            "Tame Impala is Australia's most-streamed local artist",
            "Swift still led Amazon Music's global artist ranking for the year"
        ],
        originalURL: URL(string: "https://www.nine.com.au/entertainment/celebrity/taylor-swift-beaten-out-as-top-streaming-artist-in-australia-for-2026-spotify-australia-wrapped-20261203-p61jd5.html"),
        imageURL: URL(string: "https://static.ffx.io/images/$zoom_0.2945%2C$multiply_3%2C$ratio_1.5%2C$width_756%2C$x_387%2C$y_101/t_crop_custom/c_scale%2Cw_1240%2Cq_52%2Cf_auto/80790ebbbee638b0dc8d9faf676adea8b15351f8"),
        audioFileName: "taylor_swift_spotify.mp3"
    ),
    
    // Section: Continue listening
    Article(
        title: "Why scientists are sending cancer drugs into space",
        author: "Chris James", desk: "SBS News", date: "1 Dec",
        category: "Science", symbol: "pills.fill", section: .listening,
        keyPoints: [
            "Microgravity lets researchers grow larger, more uniform crystals",
            "US company Varda launched a capsule carrying a cancer drug on 20 October",
            "The capsule is due to land in remote South Australia in the coming weeks",
            "Better crystals could make hard-to-formulate drugs easier to produce",
            "Other companies are also exploring manufacturing in space"
        ],
        originalURL: URL(string: "https://www.sbs.com.au/news/article/cancer-drugs-space/drwzaocss"),
        imageURL: URL(string: "https://assets.sbs.com.au/dims4/default/a75aa0e/2147483647/strip/true/crop/8256x4644+0+430/resize/1280x720!/quality/90/?url=https%3A%2F%2Fsbs-au-brightspot.s3.ap-southeast-2.amazonaws.com%2F2d%2F50%2F84f5314b4227b509e02c1bc4fe93%2Fgettyimages-2269217884.jpg"),
        via: "The Conversation",
        audioFileName: "cancer_drugs_space.mp3"
    ),

    // Section: News for you
    Article(
        title: "SpaceX successfully catches top of huge Starship rocket for first time", author: "Alison Francis", desk: "BBC News", date: "14 Nov",
        category: "Space", symbol: "newspaper", section: .forYou,
        keyPoints: [
            "SpaceX caught Starship's upper stage for the first time, using two giant arms on its Texas tower",
            "The ship returned after about 22 and a half hours and 14 orbits",
            "Before coming home, it released 26 Starlink satellites",
            "The booster catch was abandoned, and Elon Musk blamed low fuel",
            "NASA is relying on Starship for its planned Moon landing in 2028"
        ],
        originalURL: URL(string: "https://www.bbc.com/news/articles/ckregdgnl0xpo"),
        imageURL: URL(string: "https://ichef.bbci.co.uk/news/1536/cpsprodpb/0e6d/live/64bc2ef0-e03c-11f1-b441-2b33b063138f.jpg.webp"),
        audioFileName: "starship_catch.mp3"
    ),
    Article(
        title: "December 2026: What's in the sky this month?",
        author: "Martin Ratcliffe and Alister Ling", desk: "Astronomy Magazine",
        date: "1 Dec",
        category: "Space", symbol: "binoculars.fill", section: .forYou,
        keyPoints: [
            "Saturn is the evening highlight, with Neptune close by",
            "Jupiter dominates the night, while Mars brightens and draws closer",
            "Venus shines before sunrise, and Mercury is briefly visible low in the dawn",
            "The Geminid meteor shower peaks on 14 December in moonless skies",
            "The winter solstice falls on 21 December"
        ],
        originalURL: URL(string: "https://www.astronomy.com/observing/sky-this-month-december-2026/"),
        imageURL: URL(string: "https://www.astronomy.com/wp-content/uploads/2026/11/ASY-SM1226_01.jpg?resize=1200,630"),
        audioFileName: "december_sky.mp3"
    ),
    Article(
        title: "Gaia space telescope census of Milky Way to have 'profound impact' on astronomy",
        author: "Jacinta Bowler", desk: "ABC News", date: "2 Dec",
        category: "Space", symbol: "sparkles", section: .forYou,
        keyPoints: [
            "Gaia's latest release maps more than 2 billion stars",
            "It covers five and a half years of observations",
            "The data shows how objects move over time, not just where they are",
            "23 new dormant black holes bring the total found to 26",
            "Gaia's mission is over, but other telescopes will build on its data"
        ],
        originalURL: URL(string: "https://www.abc.net.au/news/science/2026-12-02/gaia-telescope-dr4-detections/107445682"),
        imageURL: URL(string: "https://live-production.wcms.abc-cdn.net.au/831ec30dfdcec235102100643d7ccbb1?impolicy=wcms_crop_resize&cropH=2000&cropW=3556&xPos=222&yPos=0&width=862&height=485"),
        isLiked: true,
        audioFileName: "gaia_census.mp3"
    ),

    // Section: Trending
    Article(
        title: "'A dream come true': The next James Bond has been revealed",
        author: "AFP", desk: "SBS News", date: "17 Nov",
        category: "Entertainment", symbol: "film.fill", section: .trending,
        keyPoints: [
            "Robert Pattinson has been named as the next James Bond",
            "He succeeds Daniel Craig, who last played Bond in 2021",
            "It is the first Bond film since Amazon took creative control",
            "Denis Villeneuve is directing, with a script by Steven Knight",
            "One analyst called Pattinson a very safe choice for a fresh start"
        ],
        originalURL: URL(string: "https://www.sbs.com.au/news/article/robert-pattinson-new-james-bond/vlyojp03f"),
        imageURL: URL(string: "https://assets.sbs.com.au/dims4/default/422b88c/2147483647/strip/true/crop/5052x2842+0+9/resize/1280x720!/quality/90/?url=https%3A%2F%2Fsbs-au-brightspot.s3.ap-southeast-2.amazonaws.com%2F0d%2F0d%2F5c0c1ecc4bcdb5cb701bedf4ba69%2Frobert-pattinson.jpg"),
        via: "AFP",
        isLiked: true,
        audioFileName: "james_bond_pattinson.mp3"
    ),
    Article(
        title: "Earth's oceans just hit their hottest temperature ever recorded",
        author: "Jackie Flynn Mogensen", desk: "Scientific American",
        date: "24 Aug",
        category: "Environment", symbol: "thermometer.high", section: .trending,
        keyPoints: [
            "Global ocean surface temperature hit 21.1°C on 22 August",
            "That broke the previous record, set in March 2024",
            "Scientists say warming will continue without cuts to fossil fuels"
        ],
        originalURL: URL(string: "https://www.scientificamerican.com/article/earths-oceans-just-hit-their-hottest-temperature-ever-recorded/"),
        imageURL: URL(string: "https://static.scientificamerican.com/dam/asset/2e11c900-a229-4d06-9fa5-31f2bd6fae14/sea-surface-anomaly.png?m=1787588689.522&w=1200"),
        audioFileName: "ocean_temperature_record.mp3"
    ),
    Article(
        title: "Invisible sights in space: Israel, ESA uncovers hidden black holes, planets in our galaxy",
        author: "Esther Davis", desk: "The Jerusalem Post", date: "2 Dec",
        category: "Space", symbol: "atom", section: .trending,
        keyPoints: [
            "Researchers from Tel Aviv University and ESA used Gaia data",
            "The closest known black hole is about 650 light-years away",
            "They found strong evidence for roughly 3,000 unknown planets",
            "The most massive dormant black hole found is 37 times the Sun's mass",
            "Estimates suggest about a million dormant black holes in the galaxy"
        ],
        originalURL: URL(string: "https://www.jpost.com/science/space/article-916890"),
        imageURL: URL(string: "https://images.jpost.com/image/upload/f_auto,fl_lossy/q_auto/c_fill,g_faces:center,h_720,w_1280/748937"),
        audioFileName: "black_holes_gaia.mp3"
    ),
    Article(
        title: "First time giant star 'caught in the act' of eating its neighbour",
        author: "Jacinta Bowler", desk: "ABC News", date: "19 Nov",
        category: "Science", symbol: "sun.max.fill", section: .trending,
        keyPoints: [
            "Scientists have directly watched one star engulf its companion",
            "The pair, AT2025abao, sits in the Andromeda galaxy",
            "The giant, Big Bao, is over 350 times the size of our Sun",
            "The team tracked the merger over about seven years",
            "New telescopes should help find more events like this"
        ],
        originalURL: URL(string: "https://www.abc.net.au/news/science/2026-11-19/scientists-watch-red-giant-star-eat-another-the-size-of-our-sun/107394074"),
        imageURL: URL(string: "https://live-production.wcms.abc-cdn.net.au/cc4ca5dcaf26da911a8c2361db97280e?impolicy=wcms_crop_resize&cropH=697&cropW=1240&xPos=10&yPos=117&width=862&height=485"),
        audioFileName: "star_eats_neighbour.mp3"
    ),
    Article(
        title: "The heart of Starmind: NVIDIA announces new computing platform for SpaceX AI satellites",
        author: "Mike Wall", desk: "Space.com", date: "1 Dec",
        category: "Technology", symbol: "cpu", section: .trending,
        keyPoints: [
            "NVIDIA unveiled a platform called NVIDIA Space Computing",
            "Its core is Kyber Galaxy, a space-rated AI server rack built with SpaceX",
            "It will go into SpaceX's Starmind orbital-compute satellites",
            "SpaceX has US approval for up to one million Starmind satellites",
            "Other companies are also building AI satellites"
        ],
        originalURL: URL(string: "https://www.space.com/space-exploration/satellites/the-heart-of-starmind-nvidia-announces-new-computing-platform-for-spacex-ai-satellites"),
        imageURL: URL(string: "https://cdn.mos.cms.futurecdn.net/BFhutcJCHfriKAj7f9RgEF.jpg"),
        audioFileName: "nvidia_starmind.mp3"
    )
]
