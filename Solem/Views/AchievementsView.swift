import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject private var store: TimerStore

    var body: some View {
        AchievementList(history: store.history, total: store.completedFocusSessions, error: store.historyError)
            .navigationTitle("Achievements")
            .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AchievementList: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let history: FocusHistory
    let total: Int
    let error: String?
    @State private var chosenAward: FocusMilestone?
    @State private var selection: FocusSession?
    @State private var selectedInterval: DateInterval?

    private var featured: FocusMilestone {
        chosenAward ?? FocusMilestone.allCases.last { $0.rawValue <= total } ?? .first
    }

    private func record(for award: FocusMilestone) -> FocusSession? {
        history.sessions.prefix(award.rawValue).first { $0.id == award.rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                if let error {
                    Text(error).foregroundStyle(.red)
                }
                featuredAward
                awardPicker
                progress
                Divider()
                statistics
                Divider()
                sessionHistory
            }
            .frame(maxWidth: 540)
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .toolbar {
            if let session = record(for: featured) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Share milestone", systemImage: "square.and.arrow.up") {
                        selection = session
                    }
                }
            }
        }
        .onChange(of: total) {
            if FocusHistory.milestones.contains(total) { chosenAward = nil }
        }
        .sheet(item: $selection) { session in
            FocusShareView(session: session, history: history)
        }
    }

    private var featuredAward: some View {
        VStack(spacing: 6) {
            AwardMedallion(award: featured, session: record(for: featured),
                           earned: total >= featured.rawValue, size: 200)
                .id(featured)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
                .padding(.bottom, 12)
            Text(featured.title)
                .font(.title.bold())
            Group {
                if let session = record(for: featured) {
                    Text("Unlocked \(session.end.formatted(date: .abbreviated, time: .omitted))")
                } else if total >= featured.rawValue {
                    Text("Unlocked")
                } else if total == 0 && featured == .first {
                    Text("Complete a focus session to earn this award.")
                } else {
                    Text("\(sessionCount(featured.rawValue - total)) to unlock")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private var awardPicker: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize.isAccessibilitySize ? 2 : 4)
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(FocusMilestone.allCases, id: \.self) { award in
                let earned = total >= award.rawValue
                let selected = award == featured
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        chosenAward = award
                    }
                } label: {
                    VStack(spacing: 7) {
                        AwardMedallion(award: award, session: record(for: award), earned: earned, size: 54)
                            .saturation(earned ? 1 : 0)
                            .opacity(earned ? 1 : 0.38)
                        Text(award.rawValue.formatted())
                            .font(.subheadline.weight(selected ? .bold : .medium))
                            .foregroundStyle(earned || selected ? .primary : .secondary)
                    }
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(.primary.opacity(selected ? 0.065 : 0), in: RoundedRectangle(cornerRadius: 18))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(award.title)
                .accessibilityValue(earned ? "Unlocked" : "Locked")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private var progress: some View {
        if let goal = FocusHistory.milestones.first(where: { $0 > total }) {
            VStack(spacing: 12) {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                layout {
                    Text("Next milestone")
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(total) / \(sessionCount(goal))")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                GeometryReader { geometry in
                    let fraction = CGFloat(total) / CGFloat(goal)
                    let ticks = HStack(spacing: 3) {
                        ForEach(0..<40) { _ in Capsule() }
                    }
                    ticks.foregroundStyle(.quaternary)
                        .overlay(alignment: .leading) {
                            ticks.foregroundStyle(.primary)
                                .mask(alignment: .leading) {
                                    Rectangle().frame(width: geometry.size.width * fraction)
                                }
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

private extension FocusMilestone {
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
