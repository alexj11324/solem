import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject private var store: TimerStore

    var body: some View {
        AchievementList(history: store.history, total: store.completedFocusSessions,
                        awards: store.awards, error: store.historyError)
            .navigationTitle("Achievements")
            .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AchievementList: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let history: FocusHistory
    let total: Int
    let awards: FocusAwards
    let error: String?
    @State private var chosenAward: FocusBadge?
    @State private var selection: FocusSession?
    @State private var selectedInterval: DateInterval?

    private var featured: FocusBadge {
        chosenAward ?? awards.latest ?? .sessions(.first)
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 20) {
                    if let error {
                        Text(error).foregroundStyle(.red)
                    }
                    featuredAward.padding(.top, 16).id("featured")
                    ForEach(FocusBadge.Series.allCases, id: \.self) { series in
                        awardPicker(series) { badge in
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) {
                                chosenAward = badge
                                reader.scrollTo("featured", anchor: .top)
                            }
                        }
                    }
                    progress
                    Divider()
                    statistics
                    Divider()
                    sessionHistory
                }
                .frame(maxWidth: 540)
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar {
            if let session = awards.session(for: featured) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Share badge", systemImage: "square.and.arrow.up") {
                        selection = session
                    }
                }
            }
        }
        .onChange(of: awards.latest) { chosenAward = nil }
        .sheet(item: $selection) { session in
            FocusShareView(session: session, history: history,
                           badges: awards.badges(for: session), preferred: featured)
        }
    }

    private var featuredAward: some View {
        let earned = awards.isEarned(featured)
        let session = awards.session(for: featured)
        return VStack(spacing: 6) {
            BadgeArtwork(badge: featured, session: session, earned: earned, size: 152)
                .id(featured)
                .transition(.scale(scale: 0.92).combined(with: .opacity))
                .padding(.bottom, 5)
            Text(featured.title).font(.title2.bold())
            Group {
                if let session {
                    let date = session.end.formatted(date: .abbreviated, time: .omitted)
                    Text("Earned \(date)")
                } else if earned {
                    Text("Unlocked")
                } else {
                    Label(unlockHint, systemImage: "lock.fill")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private var unlockHint: String {
        switch featured {
        case .sessions(.first): "Complete your first focus session."
        case .sessions(let goal): "\(sessionCount(goal.rawValue - total)) to unlock"
        case .hours(let goal):
            "\(formattedFocusTime(awards.hours * 3600)) of \(goal) hr total"
        case .streak(let goal):
            "Focus \(goal) days in a row. Your best is \(awards.bestStreak)."
        }
    }

    private func awardPicker(_ series: FocusBadge.Series, select: @escaping (FocusBadge) -> Void) -> some View {
        let badges = FocusBadge.all.filter { $0.series == series }
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: typeSize.isAccessibilitySize ? 2 : 4)
        return VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(series.rawValue)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(badges.filter(awards.isEarned).count) / \(badges.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(badges, id: \.self) { badge in
                    let earned = awards.isEarned(badge)
                    let selected = badge == featured
                    Button { select(badge) } label: {
                        VStack(spacing: 6) {
                            BadgeArtwork(badge: badge, session: awards.session(for: badge),
                                         earned: earned, size: 58)
                            Text(badge.caption)
                                .font(.footnote.weight(selected ? .bold : .medium))
                                .foregroundStyle(earned || selected ? .primary : .secondary)
                        }
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(.primary.opacity(selected ? 0.065 : 0), in: RoundedRectangle(cornerRadius: 18))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(badge.title)
                    .accessibilityValue(earned ? "Unlocked" : "Locked")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private var nextTarget: (fraction: Double, label: String)? {
        guard let target = FocusBadge.all.first(where: {
            $0.series == featured.series && !awards.isEarned($0)
        }) else { return nil }
        switch target {
        case .sessions(let goal):
            return (Double(total) / Double(goal.rawValue), "\(total) / \(sessionCount(goal.rawValue))")
        case .hours(let goal):
            return (awards.hours / Double(goal), "\(formattedFocusTime(awards.hours * 3600)) / \(goal) hr")
        case .streak(let goal):
            let days = history.streak(at: .now)
            return (Double(days) / Double(goal), "\(days) / \(goal) days")
        }
    }

    @ViewBuilder
    private var progress: some View {
        if let goal = nextTarget {
            VStack(spacing: 12) {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                layout {
                    Text("Next milestone")
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(goal.label)
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                HStack(spacing: 3) {
                    ForEach(0..<40) { tick in
                        Capsule().fill(.primary.opacity(tick < Int(40 * goal.fraction) ? 1 : 0.12))
                    }
                }
                .frame(height: 12)
                .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var statistics: some View {
        let days = history.streak(at: .now)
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

extension FocusBadge {
    enum Series: String, CaseIterable {
        case sessions = "Sessions"
        case hours = "Focus time"
        case streak = "Daily streak"
    }

    var series: Series {
        switch self {
        case .sessions: .sessions
        case .hours: .hours
        case .streak: .streak
        }
    }

    var title: String {
        switch self {
        case .sessions(let milestone): milestone.title
        case .hours(let n): n == 1 ? "1 hour of focus" : "\(n) hours of focus"
        case .streak(let n): "\(n)-day streak"
        }
    }

    var caption: String {
        switch self {
        case .sessions(let milestone): milestone.rawValue.formatted()
        case .hours(let n): "\(n) hr"
        case .streak(let n): "\(n) days"
        }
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
