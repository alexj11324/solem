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
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dynamicTypeSize) private var typeSize
    let history: FocusHistory
    let total: Int
    let awards: FocusAwards
    let error: String?
    let streak: Int
    @State private var chosenAward: FocusBadge?
    @State private var chosenGoal: FocusBadge?
    @State private var showingUpcoming = false

    private var goals: [AwardGoal] {
        awards.collection.filter { !awards.isEarned($0) }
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
                    Button {
                        store.tapFeedback()
                        showingUpcoming = true
                    } label: {
                        summary(next.badge, heading: "Up Next", subtitle: next.label, link: "Show All")
                    }
                    .buttonStyle(.plain)
                } else if let latest = awards.latest, awards.collection.allSatisfy(awards.isEarned) {
                    Button { showAward(latest) } label: {
                        summary(latest, heading: "Latest Award", subtitle: String(localized: "Collection complete"), link: "View")
                    }
                    .buttonStyle(.plain)
                }
                ForEach(awards.collection.filter { $0.rule == .date }) { badge in
                    let earned = awards.isEarned(badge)
                    let date = awards.session(for: badge)?.awardDate(.abbreviated)
                        ?? badge.limitedDateLabel(.abbreviated) ?? ""
                    Button { showAward(badge) } label: {
                        summary(badge, heading: "Limited Edition", subtitle: earned ? String(localized: "Earned \(date)") : date,
                                link: earned ? "View" : "Preview")
                    }
                    .buttonStyle(.plain)
                }
                ForEach(FocusBadge.Series.allCases, id: \.self) { series in
                    shelf(series)
                }
            }
            .frame(maxWidth: 540)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .awardPage("Achievements")
        .navigationDestination(isPresented: $showingUpcoming) { upcoming(goals) }
        .fullScreenCover(item: $chosenAward, content: detail)
    }

    private func showAward(_ badge: FocusBadge) {
        store.tapFeedback()
        chosenAward = badge
    }

    private func detail(_ badge: FocusBadge) -> some View {
        AwardDetailView(badge: badge, history: history, awards: awards,
                        goal: goals.first { $0.badge == badge })
    }

    private func summary(_ badge: FocusBadge, heading: LocalizedStringKey, subtitle: String, link: LocalizedStringKey) -> some View {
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
                    Button {
                        store.tapFeedback()
                        chosenGoal = target.badge
                    } label: {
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
        let badges = awards.collection.filter { $0.series == series }
        let wide = typeSize.isAccessibilitySize
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: wide ? 2 : 4)
        return VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(series.title)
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
                    Button { showAward(badge) } label: {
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
}

struct StatsView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: FocusSession?
    @State private var tagSheet: FocusTagSheet.Target?
    @State private var selectedInterval: DateInterval?

    private var history: FocusHistory { store.history }
    private var total: Int { store.completedFocusSessions }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if let error = store.historyError {
                    Text(error).foregroundStyle(.red)
                }
                FocusChart(history: history, selectedInterval: $selectedInterval)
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
        .background(Color(uiColor: .systemBackground))
        .navigationTitle("Stats")
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $tagSheet) { target in
            FocusTagSheet(target: target)
        }
        .sheet(item: $selection) { session in
            FocusShareView(session: session, history: history, badges: store.awards.badges(for: session),
                           defaultsToBadge: false)
        }
    }

    private var statistics: some View {
        let days = history.streak(at: .now)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 22))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
        let summary = layout {
            statistic("All time", sessions: history.sessions, count: total)
            if days > 0 {
                Label("\(days)-day streak", systemImage: "flame.fill")
                    .font(.subheadline.weight(.medium))
                    .tint(.orange)
            }
        }
        return VStack(alignment: .leading, spacing: 14) {
            if history.sessions.isEmpty {
                summary
            } else {
                DisclosureGroup {
                    allTimeByTag
                } label: {
                    summary
                }
                .tint(.primary)
                .accessibilityIdentifier("timeByTag")
            }
            if total > history.sessions.count {
                Text("Earlier sessions count toward milestones. Time, streaks and cards start with your first recorded session.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var allTimeByTag: some View {
        let tags = store.tags
        let knownIDs = Set(tags.map(\.id))
        let totals = history.sessions.reduce(into: [String?: TimeInterval]()) {
            $0[$1.resolvedTagID(in: knownIDs), default: 0] += $1.duration
        }
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
            : AnyLayout(HStackLayout(spacing: 10))
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(tags.chartCategories, id: \.self) { tag in
                if let seconds = totals[tag?.id] {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        FocusTagDot(color: store.tagColor(for: tag?.id))
                        layout {
                            Text(tag?.displayName ?? String(localized: "Untagged"))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(formattedFocusTime(seconds)).monospacedDigit()
                                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .font(.subheadline)
        .padding(.top, 10)
    }

    private func statistic(_ label: LocalizedStringKey, sessions: [FocusSession], count: Int) -> some View {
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
        String(localized: "\(count) sessions")
    }

    private var sessionHistory: some View {
        let sessions = selectedInterval.map { interval in
            var bucket = FocusBucket(interval: interval)
            for session in history.sessions { bucket.add(session) }
            return bucket.sessions
        } ?? history.sessions
        return VStack(alignment: .leading, spacing: 18) {
            Text("Focus history")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if selectedInterval != nil && sessions.isEmpty {
                Text("No focus sessions in this interval.").foregroundStyle(.secondary)
            } else if sessions.isEmpty {
                Text("Complete a focus session to see your first card.")
                    .foregroundStyle(.secondary)
            } else {
                // Keep the heading fixed when a new filter invalidates the lazy rows' height estimates.
                sessionRows(sessions).id(selectedInterval)
            }
        }
    }

    private func sessionRows(_ sessions: [FocusSession]) -> some View {
        LazyVStack(alignment: .leading, spacing: 18) {
            ForEach(sessions.reversed()) { session in
                HStack(spacing: 12) {
                    ThemeOrb(theme: session.theme, size: 38)
                    Button {
                        store.tapFeedback()
                        tagSheet = .session(session.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text([session].focusTime).font(.headline)
                            Text(session.end.formatted(date: .abbreviated, time: .shortened))
                                .foregroundStyle(.secondary)
                            HStack(spacing: 6) {
                                FocusTagDot(color: store.tagColor(for: session.tagID))
                                Text(store.tag(for: session.tagID)?.displayName ?? String(localized: "Add tag"))
                                Image(systemName: "pencil").font(.caption)
                            }
                        }
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .accessibilityHint("Change the tag for this session")
                    .accessibilityIdentifier("historyTag-\(session.id)")
                    Button {
                        store.tapFeedback()
                        selection = session
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Share focus")
                    .accessibilityValue(session.end.formatted(date: .abbreviated, time: .shortened))
                    .accessibilityHint("Preview and share this session")
                }
                .buttonStyle(.plain)
            }
        }
    }
}


private extension View {
    func awardPage(_ title: LocalizedStringKey) -> some View {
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
        let goal = badge.target
        switch badge.rule {
        case .sessions:
            fraction = Double(sessions) / Double(goal)
            label = String(localized: "\(sessions) of \(goal)")
            shortProgress = label
        case .hours:
            fraction = hours / Double(goal)
            label = String(localized: "\(formattedFocusTime(hours * 3600)) of \(goal) hr")
            let currentHours = hours.formatted(.number.precision(.fractionLength(0...1)).rounded(rule: .down))
            shortProgress = String(localized: "\(currentHours) of \(goal)")
        case .streak:
            fraction = Double(streak) / Double(goal)
            label = String(localized: "\(streak) of \(goal) days")
            shortProgress = String(localized: "\(streak) of \(goal)")
        case .date:
            return nil
        }
    }
}

extension FocusBadge {
    enum Series: String, CaseIterable {
        case sessions = "Sessions"
        case hours = "Focus time"
        case streak = "Daily streak"

        var title: LocalizedStringKey {
            switch self {
            case .sessions: return "Sessions"
            case .hours: return "Focus time"
            case .streak: return "Daily streak"
            }
        }
    }

    var series: Series? {
        switch rule {
        case .sessions: .sessions
        case .hours: .hours
        case .streak: .streak
        case .date: nil
        }
    }

    var title: String {
        catalogEntry?.title ?? defaultTitle
    }

    var defaultTitle: String {
        switch rule {
        case .sessions: return target == 1 ? String(localized: "First session") : String(localized: "\(target) sessions")
        case .hours: return String(localized: "\(target) hours of focus")
        case .streak: return String(localized: "\(target)-day streak")
        case .date: return self == .christmas2026 ? String(localized: "Christmas 2026") : (limitedDateLabel(.long) ?? "")
        }
    }

    var caption: String {
        if let entry = catalogEntry { return entry.caption }
        switch rule {
        case .sessions: return target.formatted()
        case .hours: return String(localized: "\(target) hr")
        case .streak: return String(localized: "\(target) days")
        case .date: return title
        }
    }

    var shortTitle: String {
        if case .hours(let hours) = self, title == defaultTitle { return String(localized: "\(hours) hours") }
        return title
    }

    // Diameter of the central setting as a fraction of each glass award.
    var insetRatio: CGFloat? {
        if let inset = catalogEntry?.inset { return CGFloat(inset) }
        switch self {
        case .sessions(.first): return 0.59
        case .sessions(.ten): return 0.34
        case .sessions(.fifty): return 0.32
        case .sessions(.hundred): return 0.29
        default: return nil
        }
    }

    private var bundledArtwork: (art: String, outline: String?)? {
        switch self {
        case .sessions(.first): ("FirstAward", nil)
        case .sessions(.ten): ("TenAward", nil)
        case .sessions(.fifty): ("FiftyAward", nil)
        case .sessions(.hundred): ("HundredAward", nil)
        case .hours(1): ("HourOne", "HourOneOutline")
        case .hours(5): ("HourFive", "HourFiveOutline")
        case .hours(25): ("HourTwentyFive", "HourTwentyFiveOutline")
        case .hours(100): ("HourHundred", "HourHundredOutline")
        case .streak(3): ("StreakThree", "StreakThreeOutline")
        case .streak(7): ("StreakSeven", "StreakSevenOutline")
        case .streak(14): ("StreakFourteen", "StreakFourteenOutline")
        case .streak(30): ("StreakThirty", "StreakThirtyOutline")
        case .christmas2026: ("Christmas2026", "Christmas2026Outline")
        default: nil
        }
    }

    private static let imageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 64 * 1_024 * 1_024
        return cache
    }()

    func image(outline: Bool = false) -> UIImage? {
        let catalog = ContentCatalog.current
        let entry = catalog?.badges.first { $0.id == id }
        let key = outline ? entry?.outline : entry?.art
        if let catalog, let key, let url = catalog.assetURL(key) {
            let cacheKey = "\(catalog.revision):\(url.path)" as NSString
            if let image = Self.imageCache.object(forKey: cacheKey) { return image }
            if let image = UIImage(contentsOfFile: url.path) {
                let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
                Self.imageCache.setObject(image, forKey: cacheKey, cost: cost)
                return image
            }
        }
        let bundled = outline ? bundledArtwork?.outline : bundledArtwork?.art
        return bundled.flatMap { UIImage(named: $0) }
    }
}

struct BadgeArtwork: View {
    let badge: FocusBadge
    let session: FocusSession?
    let earned: Bool
    let size: CGFloat

    var body: some View {
        if let insetRatio = badge.insetRatio, let image = badge.image() {
            let center = size * insetRatio
            Image(uiImage: image)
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
                .saturation(earned ? 1 : 0)
                .opacity(earned ? 1 : 0.5)
                .accessibilityHidden(true)
        } else {
            let outline = earned ? nil : badge.image(outline: true)
            if let image = outline ?? badge.image() {
                Image(uiImage: image)
                    .resizable()
                    .renderingMode(outline == nil ? .original : .template)
                    .foregroundStyle(.secondary)
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .saturation(!earned && outline == nil ? 0 : 1)
                    .opacity(!earned && outline == nil ? 0.5 : 1)
                    .accessibilityHidden(true)
            }
        }
    }
}

extension Array where Element == FocusSession {
    var focusTime: String {
        formattedFocusTime(reduce(0) { $0 + $1.duration })
    }
}

func formattedFocusTime(_ seconds: TimeInterval, width: Duration.UnitsFormatStyle.UnitWidth = .abbreviated) -> String {
    let units: Set<Duration.UnitsFormatStyle.Unit> = seconds > 0 && seconds < 60 ? [.seconds] : [.hours, .minutes]
    return Duration.seconds(seconds.rounded(.down)).formatted(.units(allowed: units, width: width,
                                                                     fractionalPart: .hide(rounded: .down)))
}

struct ThemeOrb: View {
    let theme: SolemTheme
    let size: CGFloat

    var body: some View {
        theme.orbImage
            .resizable()
            .frame(width: size, height: size)
            .scaleEffect(1.3)
            .clipShape(Circle())
            .accessibilityLabel(theme.displayName)
    }
}
