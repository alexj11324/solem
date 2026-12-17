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
    @EnvironmentObject private var pro: ProStore
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selectedInterval: DateInterval?
    @State private var selectedPeriod: FocusPeriod = .week
    @State private var tagFilter: StatsTagFilter = .all
    @State private var showingPricing = false
    @State private var demoHistoryCache: FocusHistory?

    private var allowsFocusStats: Bool { store.canUse(.focusStats) }
    private var isDemoPreview: Bool { !allowsFocusStats }
    private var displayedHistory: FocusHistory {
        isDemoPreview ? (demoHistoryCache ?? Self.cachedDemoHistory(calendar: calendar)) : store.history
    }
    private var displayedTotal: Int {
        isDemoPreview ? displayedHistory.sessions.count : store.completedFocusSessions
    }

    private var selectedTagFilterLabel: String {
        switch tagFilter {
        case .all:
            return String(localized: "All Tags")
        case .tag(let id):
            return store.tags.first { $0.id == id }?.displayName ?? String(localized: "All Tags")
        case .untagged:
            return String(localized: "Untagged")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let error = store.historyError, !isDemoPreview {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 14)
                }

                Picker("Time range", selection: Binding(
                    get: { selectedPeriod },
                    set: { newPeriod in
                        guard newPeriod != selectedPeriod else { return }
                        store.selectionFeedback()
                        selectedPeriod = newPeriod
                    }
                )) {
                    ForEach(FocusPeriod.allCases, id: \.self) { period in
                        Text(period.title).tag(period)
                    }
                }
                .pickerStyle(.segmented)

                if isDemoPreview {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(red: 0.85, green: 0.36, blue: 0.21))
                        Text("Previewing sample data")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .accessibilityElement(children: .combine)
                }

                overviewCard

                if tagFilter != .all {
                    activeTagFilterChip
                }

                FocusChart(
                    history: displayedHistory,
                    period: selectedPeriod,
                    tagFilter: tagFilter,
                    isDemoPreview: isDemoPreview,
                    selectedInterval: $selectedInterval
                )
            }
            .frame(maxWidth: 540)
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Stats")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                tagFilterMenu
            }
        }
        .safeAreaInset(edge: .bottom) {
            if isDemoPreview {
                demoPreviewBanner
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
            }
        }
        .fullScreenCover(isPresented: $showingPricing) {
            PricingView(catalogRevision: ContentCatalog.current?.revision)
        }
        .onAppear {
            if isDemoPreview && demoHistoryCache == nil {
                demoHistoryCache = Self.cachedDemoHistory(calendar: calendar)
            }
        }
    }

    private var activeTagFilterChip: some View {
        Button {
            store.selectionFeedback()
            tagFilter = .all
        } label: {
            HStack(spacing: 6) {
                if case .tag(let id) = tagFilter {
                    FocusTagDot(color: store.tagColor(for: id))
                } else {
                    FocusTagDot(color: store.tagColor(for: nil))
                }
                Text(selectedTagFilterLabel)
                    .font(.footnote.weight(.medium))
                Image(systemName: "xmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: Capsule())
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Clear tag filter: \(selectedTagFilterLabel)")
    }

    private var tagFilterMenu: some View {
        let knownIDs = Set(store.tags.map(\.id))
        let hasUntagged = displayedHistory.sessions.contains { $0.resolvedTagID(in: knownIDs) == nil }
        return Menu {
            Button {
                guard tagFilter != .all else { return }
                store.selectionFeedback()
                tagFilter = .all
            } label: {
                if tagFilter == .all {
                    Label("All Tags", systemImage: "checkmark")
                } else {
                    Text("All Tags")
                }
            }

            ForEach(store.tags) { tag in
                Button {
                    guard tagFilter != .tag(tag.id) else { return }
                    store.selectionFeedback()
                    tagFilter = .tag(tag.id)
                } label: {
                    if tagFilter == .tag(tag.id) {
                        Label(tag.displayName, systemImage: "checkmark")
                    } else {
                        Text(tag.displayName)
                    }
                }
            }

            if hasUntagged {
                Button {
                    guard tagFilter != .untagged else { return }
                    store.selectionFeedback()
                    tagFilter = .untagged
                } label: {
                    if tagFilter == .untagged {
                        Label("Untagged", systemImage: "checkmark")
                    } else {
                        Text("Untagged")
                    }
                }
            }
        } label: {
            Image(systemName: tagFilter == .all
                  ? "line.3.horizontal.decrease"
                  : "line.3.horizontal.decrease.circle.fill")
                .symbolRenderingMode(.hierarchical)
        }
        .accessibilityLabel("Tag filter")
        .accessibilityValue(selectedTagFilterLabel)
    }

    private var overviewCard: some View {
        let days = displayedHistory.streak(at: .now, calendar: calendar)
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 0))

        return VStack(alignment: .leading, spacing: 8) {
            layout {
                overviewMetric(
                    title: "Total Sessions",
                    value: displayedTotal.formatted()
                )

                if !typeSize.isAccessibilitySize {
                    Rectangle()
                        .fill(Color(uiColor: .separator).opacity(0.45))
                        .frame(width: 1, height: 34)
                }

                overviewMetric(
                    title: "Total Focus",
                    value: formattedTotalFocusHours(displayedHistory.sessions.reduce(0) { $0 + $1.duration })
                )

                if !typeSize.isAccessibilitySize {
                    Rectangle()
                        .fill(Color(uiColor: .separator).opacity(0.45))
                        .frame(width: 1, height: 34)
                }

                overviewMetric(
                    title: "Streak",
                    value: days > 0 ? String(localized: "\(days)d") : "—",
                    symbol: days > 0 ? "flame.fill" : nil,
                    symbolColor: .orange
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .accessibilityIdentifier("timeByTag")

            if !isDemoPreview && store.completedFocusSessions > store.history.sessions.count {
                Text("Earlier sessions count toward milestones. Time, streaks, and stats start from your first recorded session.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
            }
        }
    }

    private func overviewMetric(
        title: LocalizedStringKey,
        value: String,
        symbol: String? = nil,
        symbolColor: Color = .primary
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            HStack(spacing: 4) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.subheadline)
                        .foregroundStyle(symbolColor)
                }
                Text(value)
                    .font(.title3.bold())
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, typeSize.isAccessibilitySize ? 0 : 8)
        .accessibilityElement(children: .combine)
    }

    private var demoPreviewBanner: some View {
        HStack(spacing: 12) {
            Text("Upgrade to Solem Pro to unlock your focus stats.")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button {
                store.tapFeedback()
                showingPricing = true
            } label: {
                Text("Explore")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(red: 0.68, green: 0.25, blue: 0.12))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.white, in: Capsule())
                    .fixedSize()
            }
            .buttonStyle(.plain)
            .disabled(!pro.isConfigured)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.87, green: 0.37, blue: 0.22),
                    Color(red: 0.76, green: 0.28, blue: 0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .shadow(color: .black.opacity(0.22), radius: 14, y: 6)
    }

    private static var demoCacheDay: Int?
    private static var demoCacheValue: FocusHistory?

    private static func cachedDemoHistory(calendar: Calendar) -> FocusHistory {
        let today = FocusHistory.day(for: .now, calendar: calendar)
        if demoCacheDay == today, let cached = demoCacheValue {
            return cached
        }
        let generated = demoHistory(now: .now, calendar: calendar)
        demoCacheDay = today
        demoCacheValue = generated
        return generated
    }

    private static func demoHistory(now: Date, calendar: Calendar) -> FocusHistory {
        // Realistic daily templates where every active day mixes Work, Study, and Reading
        // so stacked bars in Day/Week/Month/Year clearly demonstrate multi-tag tracking
        // and produce an authentic morning peak + afternoon wave + evening reading curve.
        struct DemoSlot {
            let hour: Int
            let minute: Int
            let minutes: Int
            let tag: String
            let theme: SolemTheme
        }

        let dayTemplates: [[DemoSlot]] = [
            // Deep weekday: strong morning Work peak, afternoon Study, evening Reading
            [
                DemoSlot(hour: 9, minute: 15, minutes: 50, tag: "work", theme: .amberSun),
                DemoSlot(hour: 10, minute: 30, minutes: 45, tag: "work", theme: .flutedGlass),
                DemoSlot(hour: 14, minute: 20, minutes: 40, tag: "study", theme: .water),
                DemoSlot(hour: 16, minute: 10, minutes: 30, tag: "work", theme: .nocturneGrain),
                DemoSlot(hour: 20, minute: 45, minutes: 25, tag: "reading", theme: .curlInk),
            ],
            // Balanced weekday: Work + Study + Reading all clearly visible in the same bar
            [
                DemoSlot(hour: 9, minute: 40, minutes: 45, tag: "work", theme: .amberSun),
                DemoSlot(hour: 11, minute: 10, minutes: 35, tag: "study", theme: .water),
                DemoSlot(hour: 15, minute: 0, minutes: 45, tag: "work", theme: .flutedGlass),
                DemoSlot(hour: 21, minute: 15, minutes: 30, tag: "reading", theme: .curlInk),
            ],
            // Study-heavy day with morning Work & evening Reading
            [
                DemoSlot(hour: 8, minute: 50, minutes: 30, tag: "work", theme: .nocturneGrain),
                DemoSlot(hour: 10, minute: 20, minutes: 50, tag: "study", theme: .water),
                DemoSlot(hour: 14, minute: 45, minutes: 45, tag: "study", theme: .flutedGlass),
                DemoSlot(hour: 17, minute: 15, minutes: 25, tag: "work", theme: .amberSun),
                DemoSlot(hour: 21, minute: 0, minutes: 35, tag: "reading", theme: .curlInk),
            ],
            // Lighter mid-week day: still mixes Work + Study + Reading
            [
                DemoSlot(hour: 10, minute: 10, minutes: 40, tag: "work", theme: .amberSun),
                DemoSlot(hour: 15, minute: 30, minutes: 30, tag: "study", theme: .water),
                DemoSlot(hour: 20, minute: 30, minutes: 25, tag: "reading", theme: .curlInk),
            ],
            // High-output day: morning peak + afternoon sprint + evening reading
            [
                DemoSlot(hour: 9, minute: 0, minutes: 50, tag: "work", theme: .amberSun),
                DemoSlot(hour: 10, minute: 15, minutes: 50, tag: "work", theme: .flutedGlass),
                DemoSlot(hour: 11, minute: 25, minutes: 30, tag: "study", theme: .water),
                DemoSlot(hour: 14, minute: 30, minutes: 45, tag: "work", theme: .nocturneGrain),
                DemoSlot(hour: 16, minute: 30, minutes: 35, tag: "study", theme: .water),
                DemoSlot(hour: 21, minute: 20, minutes: 30, tag: "reading", theme: .curlInk),
            ],
        ]

        var sessions: [FocusSession] = []
        var number = 1

        for dayOffset in stride(from: 365, through: 1, by: -1) {
            // Keep a strong recent streak, with occasional rest days earlier in the year.
            if dayOffset > 14 && (dayOffset * 7 + 3) % 8 == 0 { continue }
            guard let day = calendar.date(byAdding: .day, value: -dayOffset, to: now) else { continue }
            let template = dayTemplates[dayOffset % dayTemplates.count]
            for slot in template {
                guard let end = calendar.date(bySettingHour: slot.hour, minute: slot.minute, second: 0, of: day) else { continue }
                sessions.append(FocusSession(
                    number: number,
                    end: end,
                    duration: TimeInterval(slot.minutes * 60),
                    theme: slot.theme,
                    focusDay: FocusHistory.day(for: end, calendar: calendar),
                    tagID: slot.tag,
                    syncID: "demo-\(number)"
                ))
                number += 1
            }
        }

        // Realistic non-overlapping daytime sessions for today (filtered strictly to <= now).
        let todaySlots: [DemoSlot] = [
            DemoSlot(hour: 9, minute: 15, minutes: 45, tag: "work", theme: .amberSun),
            DemoSlot(hour: 10, minute: 30, minutes: 35, tag: "study", theme: .water),
            DemoSlot(hour: 11, minute: 40, minutes: 50, tag: "work", theme: .flutedGlass),
            DemoSlot(hour: 14, minute: 20, minutes: 30, tag: "reading", theme: .curlInk),
            DemoSlot(hour: 16, minute: 10, minutes: 40, tag: "study", theme: .nocturneGrain),
            DemoSlot(hour: 20, minute: 30, minutes: 30, tag: "reading", theme: .curlInk),
        ]
        var addedToday = false
        for slot in todaySlots {
            guard let end = calendar.date(bySettingHour: slot.hour, minute: slot.minute, second: 0, of: now),
                  end <= now else { continue }
            sessions.append(FocusSession(
                number: number,
                end: end,
                duration: TimeInterval(slot.minutes * 60),
                theme: slot.theme,
                focusDay: FocusHistory.day(for: end, calendar: calendar),
                tagID: slot.tag,
                syncID: "demo-\(number)"
            ))
            number += 1
            addedToday = true
        }
        // If opened very early in the morning before 9:15 AM, add 1–2 non-overlapping sessions cleanly inside [todayStart, now].
        if !addedToday {
            let todayStart = calendar.startOfDay(for: now)
            let availableMinutes = Int(now.timeIntervalSince(todayStart) / 60)
            if availableMinutes >= 25 {
                let firstEnd = now.addingTimeInterval(-120)
                let firstMinutes = min(40, max(20, availableMinutes - 5))
                sessions.append(FocusSession(
                    number: number,
                    end: firstEnd,
                    duration: TimeInterval(firstMinutes * 60),
                    theme: .amberSun,
                    focusDay: FocusHistory.day(for: firstEnd, calendar: calendar),
                    tagID: "work",
                    syncID: "demo-\(number)"
                ))
            }
        }
        return FocusHistory(sessions: sessions)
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
        case hours = "Focus Time"
        case streak = "Daily Streak"

        var title: LocalizedStringKey {
            switch self {
            case .sessions: return "Sessions"
            case .hours: return "Focus Time"
            case .streak: return "Daily Streak"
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

func formattedTotalFocusHours(_ seconds: TimeInterval) -> String {
    guard seconds >= 3600 else {
        return formattedFocusTime(seconds, width: .narrow)
    }
    return Duration.seconds(seconds).formatted(.units(allowed: [.hours], width: .narrow,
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
