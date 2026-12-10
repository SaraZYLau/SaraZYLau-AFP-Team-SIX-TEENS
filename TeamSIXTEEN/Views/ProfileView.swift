import SwiftUI

// MARK: - Profile
// Interest edits stay on this page until Save preferences applies them to the
// shared store and the personalised Today feed.
struct ProfileView: View {
    @Environment(NewsStore.self) private var store
    @State private var draftCategories: Set<String> = []
    @State private var showSavedConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    ProfileHeader(selectedCount: draftCategories.count)
                    InterestsSection(
                        categories: store.categories,
                        selected: draftCategories,
                        toggle: { category in
                            if draftCategories.contains(category) {
                                draftCategories.remove(category)
                            } else {
                                draftCategories.insert(category)
                            }
                            showSavedConfirmation = false
                        },
                        save: {
                            store.preferredCategories = draftCategories
                            showSavedConfirmation = true
                        },
                        showSavedConfirmation: showSavedConfirmation
                    )
                    ListeningSection(totals: store.listeningByCategory)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .navigationTitle("Profile")
            .onAppear {
                draftCategories = store.preferredCategories
                showSavedConfirmation = false
            }
            .voidScreen()
        }
    }
}

// MARK: - Introduction
private struct ProfileHeader: View {
    let selectedCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "person.crop.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(Color.neonOrange)
                .accessibilityHidden(true)

            Text("Your news, your way")
                .font(.title2.bold())
            Text("Choose what interests you and discover more stories you'll enjoy.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Label {
                if selectedCount == 1 {
                    Text("1 interest selected")
                } else {
                    Text("\(selectedCount) interests selected")
                }
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.cream)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(LinearGradient.listening, in: RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - Interests
// The grid edits a local draft. Save applies that draft to the shared store.
private struct InterestsSection: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var saveCount = 0
    let categories: [String]
    let selected: Set<String>
    let toggle: (String) -> Void
    let save: () -> Void
    let showSavedConfirmation: Bool
    private let columns = [GridItem(.adaptive(minimum: 145), spacing: 16)]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Your interests")
                    .font(.title2.bold())
                Text("Choose your topics, then save to update News for you on Today.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(categories, id: \.self) { category in
                    InterestTile(
                        category: category,
                        isSelected: selected.contains(category)
                    ) {
                        toggle(category)
                    }
                }
            }

            Button {
                // Count every save so the tick can animate again on repeated taps.
                save()
                saveCount += 1
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .symbolEffect(.bounce, value: reduceMotion ? 0 : saveCount)
                        .opacity(showSavedConfirmation ? 1 : 0)
                        .accessibilityHidden(true)
                    Text("Save preferences")
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .foregroundStyle(Color.ink)
            .background(Color.neonOrange, in: Capsule())

            if showSavedConfirmation {
                Label("Preferences saved", systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.cream)
                    .accessibilityAddTraits(.isStaticText)
            } else if selected.isEmpty {
                Text("Save with no topics to use the curated feed.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct InterestTile: View {
    let category: String
    let isSelected: Bool
    let action: () -> Void

    private var symbol: String {
        switch category {
        case "AI & Technology", "Technology": "cpu"
        case "Business & Economy": "chart.line.uptrend.xyaxis"
        case "Cybersecurity": "lock.shield"
        case "Gaming & Entertainment", "Gaming", "Entertainment": "play.rectangle"
        case "Politics & Policy": "building.columns"
        case "Science & Space", "Space", "Astronomy": "sparkles"
        case "Science": "flask"
        case "Environment": "leaf"
        default: "newspaper"
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: symbol)
                        .font(.title3)
                        .foregroundStyle(isSelected ? Color.neonOrange : Color.warmGrey)
                        .accessibilityHidden(true)
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "plus.circle")
                        .foregroundStyle(isSelected ? Color.neonOrange : Color.warmGrey)
                        .accessibilityHidden(true)
                }
                Text(category)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(Color.cream)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, minHeight: 82, alignment: .topLeading)
            .padding(14)
            .background(isSelected ? Color.electric.opacity(0.45) : Color.raised.opacity(0.55),
                        in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.neonOrange : Color.clear, lineWidth: 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityHint(isSelected ? "Remove this interest" : "Add this interest")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Listening activity
// Values are approximate active listening time and include repeated listens.
private struct ListeningSection: View {
    let totals: [String: Double]

    private var sortedTotals: [(category: String, seconds: Double)] {
        totals.map { (category: $0.key, seconds: $0.value) }
            .filter { $0.seconds > 0 }
            .sorted {
                $0.seconds == $1.seconds
                    ? $0.category < $1.category
                    : $0.seconds > $1.seconds
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Your listening")
                    .font(.title2.bold())
                Text("Approximate time played by topic.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if sortedTotals.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "headphones")
                        .font(.title2)
                        .foregroundStyle(Color.neonOrange)
                        .accessibilityHidden(true)
                    Text("Your listening activity will appear here.")
                        .font(.subheadline.weight(.semibold))
                    Text("Play an article to get started.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Color.raised.opacity(0.45), in: RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 16) {
                    ForEach(sortedTotals, id: \.category) { item in
                        ListeningRow(category: item.category,
                                     seconds: item.seconds,
                                     maximum: sortedTotals.first?.seconds ?? 1)
                    }
                }
                .padding(18)
                .background(Color.raised.opacity(0.45), in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }
}

private struct ListeningRow: View {
    let category: String
    let seconds: Double
    let maximum: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(category).font(.subheadline.weight(.semibold))
                Spacer()
                Text(duration(seconds))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: seconds, total: max(maximum, 1))
                .tint(.neonOrange)
                .accessibilityLabel("\(category) listening time")
                .accessibilityValue(duration(seconds))
        }
    }

    private func duration(_ seconds: Double) -> String {
        let total = Int(seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let remainingSeconds = total % 60
        if hours > 0 { return "\(hours) hr \(minutes) min" }
        if minutes > 0 { return "\(minutes) min \(remainingSeconds) sec" }
        return "\(total) sec"
    }
}
