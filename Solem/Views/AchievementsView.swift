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
    let history: FocusHistory
    let total: Int
    let error: String?
    @State private var selection: FocusSession?

    var body: some View {
        List {
            if let error {
                Text(error).foregroundStyle(.red)
            }
            Section {
                let week = history.thisWeek(at: .now)
                VStack(alignment: .leading, spacing: 6) {
                    Text("This week").foregroundStyle(.secondary)
                    Text(week.focusTime)
                        .font(.largeTitle.weight(.medium))
                    Text("\(sessionCount(week.count)) · \(streakLabel)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
                LabeledContent("Total sessions", value: total.formatted())
                LabeledContent("Recorded time", value: history.sessions.focusTime)
            } footer: {
                if total > history.sessions.count {
                    Text("Earlier sessions count toward milestones. Time, streaks and cards start with your first recorded session.")
                }
            }

            Section("Milestones") {
                ForEach(FocusHistory.milestones, id: \.self) { goal in
                    milestone(goal)
                }
            }

            Section("Focus history") {
                if history.sessions.isEmpty {
                    Text("Complete a focus session to see your first card.")
                        .foregroundStyle(.secondary)
                }
                ForEach(history.sessions.reversed()) { session in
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
                        .padding(.vertical, 3)
                        .contentShape(Rectangle())
                    }
                    .accessibilityHint("Preview and share this session")
                    .buttonStyle(.plain)
                }
            }
        }
        .sheet(item: $selection) { session in
            FocusShareView(session: session, history: history)
        }
    }

    private var streakLabel: String {
        let days = history.streak(at: .now)
        return days == 0 ? "No current streak" : "\(days)-day streak"
    }

    private func sessionCount(_ count: Int) -> String {
        count == 1 ? "1 session" : "\(count) sessions"
    }

    private func milestone(_ goal: Int) -> some View {
        let session = history.sessions.first { $0.id == goal }
        let unlocked = total >= goal
        return Button {
            selection = session
        } label: {
            HStack(spacing: 14) {
                if let session {
                    ThemeOrb(theme: session.theme, size: 38)
                } else {
                    Image(systemName: unlocked ? "checkmark.circle" : "lock")
                        .foregroundStyle(.secondary)
                        .frame(width: 38, height: 38)
                        .background(.quaternary, in: Circle())
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(goal == 1 ? "First session" : sessionCount(goal))
                        .font(.headline)
                    if let session {
                        Text(session.end, style: .date)
                    } else if unlocked {
                        Text("Unlocked")
                    } else {
                        Text("\(sessionCount(goal - total)) to go")
                        if FocusHistory.milestones.first(where: { $0 > total }) == goal {
                            ProgressView(value: Double(total), total: Double(goal))
                        }
                    }
                }
                .font(.subheadline)
                Spacer()
                if session != nil {
                    Image(systemName: "square.and.arrow.up").foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(session == nil)
    }
}

extension Array where Element == FocusSession {
    var focusTime: String {
        let seconds = reduce(0) { $0 + $1.duration }
        let units: Set<Duration.UnitsFormatStyle.Unit> = seconds < 60 ? [.seconds] : [.hours, .minutes]
        return Duration.seconds(seconds.rounded(.down)).formatted(.units(allowed: units, width: .abbreviated,
                                                                         fractionalPart: .hide(rounded: .down)))
    }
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
