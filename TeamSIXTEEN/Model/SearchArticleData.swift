import Foundation
import NaturalLanguage

// MARK: - Importing the search dataset
// The original CSV was converted to hedzup_articles.json during development.
// This loader reads the bundled JSON each time a NewsStore is created and converts
// its records into Article values, the common model used throughout the app.
enum SearchArticleData {
    // MARK: JSON shape
    // Decodable lets JSONDecoder match these property names to keys in each JSON
    // object. Only fields needed by the app are listed; other keys are ignored.
    // These non-optional fields must all exist and have the expected string type.
    private struct Record: Decodable {
        let title: String
        let summary: String
        let category: String
        let tags: String
        let source: String
        let sourceURL: String
        let imageURL: String
        let publishedAt: String
        let keyPoints: [String]?
        let audioScript: String
        let estimatedDurationSeconds: String
    }

    // MARK: Load and decode
    // Bundle.main locates the copy of the JSON packaged inside the app, not the
    // original CSV on the developer's computer. Data reads that file's bytes;
    // JSONDecoder then turns its array of objects into an array of Record values.
    // If any step fails, return an empty array so the original feed still works.
    // This fallback currently does not display an error to the user.
    private static func webURL(_ value: String) -> URL? {
        guard let url = URL(string: value.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    // Use the provider's sentences without inventing facts when a summary is short.
    private static func keyPoints(from summary: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = summary
        var sentences: [String] = []
        tokenizer.enumerateTokens(in: summary.startIndex..<summary.endIndex) { range, _ in
            let sentence = String(summary[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty { sentences.append(sentence) }
            return true
        }
        guard sentences.count > 5 else { return sentences }
        // Keep all source sentences, grouping the remainder into the fifth card.
        return Array(sentences.prefix(4)) + [sentences.dropFirst(4).joined(separator: " ")]
    }

    static func load() -> [Article] {
        guard let url = Bundle.main.url(forResource: "hedzup_articles", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([Record].self, from: data) else {
            return []
        }

        // MARK: Prepare date formatting
        // The export stores UTC timestamps without a zone suffix. Adding Z below
        // tells the ISO 8601 parser that the time is UTC. DateFormatter produces
        // a readable date using the device's locale and time zone.
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime]
        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        // MARK: Convert records into app articles
        // map creates one Article for every decoded record. Each Article gets an
        // ID when it is created, which remains stable while this store is alive.
        return records.map { record in
            let date = parser.date(from: record.publishedAt + "Z")
                .map { formatter.string(from: $0) } ?? record.publishedAt
            // The CSV's tags cell contained JSON text such as ["science"].
            // Decode that inner string separately; use an empty list if it fails.
            let tags = (try? JSONDecoder().decode([String].self, from: Data(record.tags.utf8))) ?? []
            // Convert the export into the same Article type used by the rest of the app.
            // The export has no author or bundled audio, so those are left empty.
            // .search prevents these records from appearing in the Today sections;
            // the narration script lets the device speak them without an MP3.
            return Article(
                title: record.title,
                author: "",
                desk: record.source,
                date: date,
                category: record.category,
                symbol: "newspaper",
                section: .search,
                keyPoints: record.keyPoints ?? keyPoints(from: record.summary),
                // Empty source links are not usable URLs; only keep web addresses.
                originalURL: webURL(record.sourceURL),
                imageURL: record.imageURL.isEmpty ? nil : URL(string: record.imageURL),
                summary: record.summary,
                tags: tags,
                audioScript: record.audioScript,
                estimatedSpeechDuration: Int(record.estimatedDurationSeconds) ?? 0
            )
        }
    }
}
