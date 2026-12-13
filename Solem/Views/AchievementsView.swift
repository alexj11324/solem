import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject private var store: TimerStore

    var body: some View {
        AchievementList(history: store.history, total: store.completedFocusSessions,
                        awards: store.awards, error: store.historyError,
                        streak: store.history.streak(at: .now))
    }
}

private struct AchievementList: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let history: FocusHistory
    let total: Int
    let awards: FocusAwards
    let error: String?
    let streak: Int
    @State private var chosenAward: FocusBadge?
    @State private var chosenGoal: FocusBadge?
    @State private var selection: FocusSession?
    @State private var selectedInterval: DateInterval?

    private var goals: [AwardGoal] {
        FocusBadge.all.filter { !awards.isEarned($0) }
            .compactMap { AwardGoal(badge: $0, sessions: total, hours: awards.hours, streak: streak) }
            .sorted { $0.fraction > $1.fraction }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if let error {
                    Text(error).foregroundStyle(.red)
                }
                let targets = goals
                if let next = targets.first {
                    NavigationLink {
                        upcoming(targets)
                    } label: {
                        summary(next.badge, heading: "Up Next", subtitle: next.label, link: "Show All")
                    }
                    .buttonStyle(.plain)
                } else if let latest = awards.latest, awards.collection.allSatisfy(awards.isEarned) {
                    Button { chosenAward = latest } label: {
                        summary(latest, heading: "Latest Award", subtitle: "Collection complete", link: "View")
                    }
                    .buttonStyle(.plain)
                }
                if awards.collection.contains(.christmas2026) {
                    let earned = awards.isEarned(.christmas2026)
                    Button { chosenAward = .christmas2026 } label: {
                        summary(.christmas2026, heading: "Limited Edition",
                                subtitle: earned ? "Earned Dec 25, 2026" : "Dec 25, 2026",
                                link: earned ? "View" : "Preview")
                    }
                    .buttonStyle(.plain)
                }
                ForEach(FocusBadge.Series.allCases, id: \.self) { series in
                    shelf(series)
                }
                Divider()
                statistics
                Divider()
                sessionHistory
            }
            .frame(maxWidth: 540)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .awardPage("Achievements")
        .fullScreenCover(item: $chosenAward, content: detail)
        .sheet(item: $selection) { session in
            FocusShareView(session: session, history: history, badges: awards.badges(for: session))
        }
    }

    private func detail(_ badge: FocusBadge) -> some View {
        AwardDetailView(badge: badge, history: history, awards: awards,
                        goal: goals.first { $0.badge == badge })
    }

    private func summary(_ badge: FocusBadge, heading: String, subtitle: String, link: String) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 14))
        return layout {
            BadgeArtwork(badge: badge, session: awards.session(for: badge),
                         earned: awards.isEarned(badge), size: 68)
            VStack(alignment: .leading, spacing: 3) {
                Text(heading).font(.headline)
                Text(badge.title).font(.subheadline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(link).font(.subheadline).foregroundStyle(Color.mint)
        }
        .padding(16)
        .background(Color(white: 0.115), in: RoundedRectangle(cornerRadius: 22))
        .multilineTextAlignment(.leading)
    }

    private func upcoming(_ targets: [AwardGoal]) -> some View {
        ScrollView {
            let count = typeSize.isAccessibilitySize ? 1 : (typeSize > .large ? 2 : 3)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: count),
                      alignment: .leading, spacing: 30) {
                ForEach(targets, id: \.badge) { target in
                    Button { chosenGoal = target.badge } label: {
                        VStack(spacing: 5) {
                            BadgeArtwork(badge: target.badge, session: nil, earned: false, size: 82)
                            VStack(spacing: 2) {
                                Text(target.badge.shortTitle).font(.footnote)
                                Text(target.shortProgress).font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(.bottom, 4)
                            ProgressView(value: target.fraction).tint(.mint)
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(target.badge.title)
                    .accessibilityValue(target.label)
                }
            }
            .frame(maxWidth: 540)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .awardPage("Up Next")
        .fullScreenCover(item: $chosenGoal, content: detail)
    }

    private func shelf(_ series: FocusBadge.Series) -> some View {
        let badges = FocusBadge.all.filter { $0.series == series }
        let wide = typeSize.isAccessibilitySize
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: wide ? 2 : 4)
        return VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(series.rawValue)
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(badges.filter(awards.isEarned).count) / \(badges.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: columns, spacing: 18) {
                ForEach(badges, id: \.self) { badge in
                    let earned = awards.isEarned(badge)
                    Button { chosenAward = badge } label: {
                        VStack(spacing: 7) {
                            Color.clear.aspectRatio(1, contentMode: .fit)
                                .frame(maxWidth: wide ? 108 : 80)
                                .overlay {
                                    GeometryReader { bounds in
                                        BadgeArtwork(badge: badge, session: awards.session(for: badge),
                                                     earned: earned, size: bounds.size.width)
                                    }
                                }
                            Text(badge.caption).font(.footnote.weight(.medium))
                                .foregroundStyle(earned ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(badge.title)
                    .accessibilityValue(earned ? "Earned" : "Locked")
                }
            }
        }
    }

    private var statistics: some View {
        let days = streak
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 22))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
        return VStack(alignment: .leading, spacing: 14) {
            FocusChart(history: history, selectedInterval: $selectedInterval)
            Divider()
            layout {
                statistic("All time", sessions: history.sessions, count: total)
                if days > 0 {
                    Label("\(days)-day streak", systemImage: "flame.fill")
                        .font(.subheadline.weight(.medium))
                        .tint(.orange)
                }
            }
            if total > history.sessions.count {
                Text("Earlier sessions count toward milestones. Time, streaks and cards start with your first recorded session.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func statistic(_ label: String, sessions: [FocusSession], count: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Text(sessions.focusTime)
                .font(.title2.weight(.semibold))
                .minimumScaleFactor(0.8)
            Text(sessionCount(count)).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func sessionCount(_ count: Int) -> String {
        count == 1 ? "1 session" : "\(count) sessions"
    }

    private var sessionHistory: some View {
        let sessions = selectedInterval.map { interval in
            history.sessions.filter { $0.end >= interval.start && $0.start < interval.end }
        } ?? history.sessions
        return LazyVStack(alignment: .leading, spacing: 18) {
            Text("Focus history")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if selectedInterval != nil && sessions.isEmpty {
                Text("No focus sessions in this interval.").foregroundStyle(.secondary)
            } else if sessions.isEmpty {
                Text("Complete a focus session to see your first card.")
                    .foregroundStyle(.secondary)
            }
            ForEach(sessions.reversed()) { session in
                Button {
                    selection = session
                } label: {
                    HStack(spacing: 14) {
                        ThemeOrb(theme: session.theme, size: 38)
                        VStack(alignment: .leading, spacing: 3) {
                            Text([session].focusTime).font(.headline)
                            Text(session.end.formatted(date: .abbreviated, time: .shortened))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "square.and.arrow.up").foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityHint("Preview and share this session")
                .buttonStyle(.plain)
            }
        }
    }
}


private extension View {
    func awardPage(_ title: String) -> some View {
        self.background(Color.black.ignoresSafeArea())
            .environment(\.colorScheme, .dark)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

struct AwardGoal {
    let badge: FocusBadge
    let fraction: Double
    let label: String
    let shortProgress: String

    init?(badge: FocusBadge, sessions: Int, hours: Double, streak: Int) {
        self.badge = badge
        switch badge {
        case .sessions(let goal):
            fraction = Double(sessions) / Double(goal.rawValue)
            label = "\(sessions) of \(goal.rawValue)"
            shortProgress = label
        case .hours(let goal):
            fraction = hours / Double(goal)
            label = "\(formattedFocusTime(hours * 3600)) of \(goal) hr"
            shortProgress = "\(hours.formatted(.number.precision(.fractionLength(0...1)).rounded(rule: .down))) of \(goal)"
        case .streak(let goal):
            fraction = Double(streak) / Double(goal)
            label = "\(streak) of \(goal) days"
            shortProgress = "\(streak) of \(goal)"
        case .christmas2026:
            return nil
        }
    }
}

extension FocusMilestone {
    var title: String {
        self == .first ? "First session" : "\(rawValue) sessions"
    }

    // Diameter of the central setting as a fraction of each glass award.
    var artwork: (image: ImageResource, insetRatio: CGFloat) {
        switch self {
        case .first: return (.firstAward, 0.59)
        case .ten: return (.tenAward, 0.34)
        case .fifty: return (.fiftyAward, 0.32)
        case .hundred: return (.hundredAward, 0.29)
        }
    }
}

extension FocusBadge: Identifiable {
    var id: Self { self }

    enum Series: String, CaseIterable {
        case sessions = "Sessions"
        case hours = "Focus time"
        case streak = "Daily streak"
    }

    var series: Series? {
        switch self {
        case .sessions: .sessions
        case .hours: .hours
        case .streak: .streak
        case .christmas2026: nil
        }
    }

    var title: String {
        switch self {
        case .sessions(let milestone): milestone.title
        case .hours(let n): n == 1 ? "1 hour of focus" : "\(n) hours of focus"
        case .streak(let n): "\(n)-day streak"
        case .christmas2026: "Christmas 2026"
        }
    }

    var caption: String {
        switch self {
        case .sessions(let milestone): milestone.rawValue.formatted()
        case .hours(let n): "\(n) hr"
        case .streak(let n): "\(n) days"
        case .christmas2026: title
        }
    }

    var shortTitle: String {
        if case .hours(let hours) = self { return hours == 1 ? "1 hour" : "\(hours) hours" }
        return title
    }

    var medal: ImageResource? { artwork?.enamel }

    var artwork: (enamel: ImageResource, outline: ImageResource)? {
        switch self {
        case .hours(1): (.hourOne, .hourOneOutline)
        case .hours(5): (.hourFive, .hourFiveOutline)
        case .hours(25): (.hourTwentyFive, .hourTwentyFiveOutline)
        case .hours(100): (.hourHundred, .hourHundredOutline)
        case .streak(3): (.streakThree, .streakThreeOutline)
        case .streak(7): (.streakSeven, .streakSevenOutline)
        case .streak(14): (.streakFourteen, .streakFourteenOutline)
        case .streak(30): (.streakThirty, .streakThirtyOutline)
        case .christmas2026: (.christmas2026, .christmas2026Outline)
        default: nil
        }
    }
}

struct BadgeArtwork: View {
    let badge: FocusBadge
    let session: FocusSession?
    let earned: Bool
    let size: CGFloat

    var body: some View {
        if case .sessions(let milestone) = badge {
            AwardMedallion(award: milestone, session: session, earned: earned, size: size)
                .saturation(earned ? 1 : 0)
                .opacity(earned ? 1 : 0.5)
        } else if let artwork = badge.artwork {
            Image(earned ? artwork.enamel : artwork.outline)
                .resizable()
                .renderingMode(earned ? .original : .template)
                .foregroundStyle(.secondary)
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

private struct AwardMedallion: View {
    let award: FocusMilestone
    let session: FocusSession?
    let earned: Bool
    let size: CGFloat

    var body: some View {
        let center = size * award.artwork.insetRatio
        Image(award.artwork.image)
            .resizable()
            .frame(width: size, height: size)
            .overlay {
                if let session {
                    ThemeOrb(theme: session.theme, size: center)
                } else {
                    Image(systemName: earned ? "checkmark" : "lock.fill")
                        .font(.system(size: center * 0.46, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
            .accessibilityHidden(true)
    }
}

extension Array where Element == FocusSession {
    var focusTime: String {
        formattedFocusTime(reduce(0) { $0 + $1.duration })
    }
}

func formattedFocusTime(_ seconds: TimeInterval) -> String {
    let units: Set<Duration.UnitsFormatStyle.Unit> = seconds > 0 && seconds < 60 ? [.seconds] : [.hours, .minutes]
    return Duration.seconds(seconds.rounded(.down)).formatted(.units(allowed: units, width: .abbreviated,
                                                                     fractionalPart: .hide(rounded: .down)))
}

struct ThemeOrb: View {
    let theme: SolemTheme
    let size: CGFloat

    var body: some View {
        Image(theme.artwork.image)
            .resizable()
            .frame(width: size, height: size)
            .scaleEffect(1.3)
            .clipShape(Circle())
            .accessibilityLabel(theme.displayName)
    }
}
