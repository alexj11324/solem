import Foundation

struct FocusTag: Codable, Identifiable, Hashable {
    static let builtIns = [
        Self(id: "work", name: "Work"),
        Self(id: "study", name: "Study"),
        Self(id: "reading", name: "Reading")
    ]

    let id: String
    var name: String
    var isArchived = false
    var createdAt: Date?
    var renamedAt: Date?
    var archiveChangedAt: Date?
    var isBuiltIn: Bool { Self.builtIns.contains { $0.id == id } }

    var displayName: String {
        switch id {
        case "work": return String(localized: "Work")
        case "study": return String(localized: "Study")
        case "reading": return String(localized: "Reading")
        default: return name
        }
    }
}

extension Array where Element == FocusTag {
    // Both charts use the full archive order, with untagged time last.
    var chartCategories: [FocusTag?] { map(Optional.some) + [nil] }
}

struct FocusSession: Codable, Identifiable, Equatable {
    // The lifetime number includes sessions completed before detailed tracking.
    var number: Int
    let end: Date
    let duration: TimeInterval
    let theme: SolemTheme
    // This optional field is absent from archives written before streak badges.
    var focusDay: Int?
    // Intervals preserve their actual focus windows for reports that cross a break or pause.
    var focusIntervals: [DateInterval]?
    var tagID: String?
    var syncID: String?
    var tagChangedAt: Date?
    var startedAt: Date?

    // Old archives have just a lifetime number. Include the original time
    // and duration to distinguish separate devices' sessions with that number.
    var id: String {
        syncID ?? "legacy-\(number)-\(end.timeIntervalSinceReferenceDate.bitPattern)-\(duration.bitPattern)"
    }

    private enum CodingKeys: String, CodingKey {
        case number = "id"
        case end, duration, theme, focusDay, focusIntervals, tagID, syncID, tagChangedAt, startedAt
    }

    var start: Date { startedAt ?? focusIntervals?.first?.start ?? end.addingTimeInterval(-duration) }

    static func startedEarlier(_ first: Self, _ second: Self) -> Bool {
        (first.start, first.id) < (second.start, second.id)
    }

    // Missing projects count as untagged without rewriting the record. Archived IDs remain known.
    func resolvedTagID(in knownTagIDs: Set<String>?) -> String? {
        tagID.flatMap { knownTagIDs?.contains($0) == false ? nil : $0 }
    }

    // The award keeps the civil date on which it was earned, including after travel.
    func awardDate(_ style: Date.FormatStyle.DateStyle) -> String {
        guard let focusDay else { return end.formatted(date: style, time: .omitted) }
        let day = Date(timeIntervalSince1970: Double(focusDay) * 86_400)
        var format = Date.FormatStyle(date: style, time: .omitted)
        format.timeZone = TimeZone(secondsFromGMT: 0)!
        return day.formatted(format)
    }
}

enum FocusMilestone: Int, CaseIterable {
    case first = 1
    case ten = 10
    case fifty = 50
    case hundred = 100
}

struct FocusHistory: Codable {
    static let milestones = FocusMilestone.allCases.map(\.rawValue)
    var sessions: [FocusSession] = []

    // A session on another device can finish while this one is still running.
    // Preserve each key and number completed sessions in the order they began.
    mutating func insert(_ session: FocusSession, total: Int) -> FocusSession {
        let index = sessions.firstIndex { FocusSession.startedEarlier(session, $0) } ?? sessions.count
        sessions.insert(session, at: index)
        for i in index..<sessions.count {
            sessions[i].syncID = sessions[i].id
            sessions[i].number = total - sessions.count + i + 1
        }
        return sessions[index]
    }

    static func day(for date: Date, calendar: Calendar = .current) -> Int {
        // Map each local civil date to the corresponding day number in UTC.
        let localSeconds = date.timeIntervalSince1970 + Double(calendar.timeZone.secondsFromGMT(for: date))
        return Int(floor(localSeconds / 86_400))
    }

    mutating func recordMissingDays(calendar: Calendar = .current) -> Bool {
        var updated = false
        for index in sessions.indices where sessions[index].focusDay == nil {
            sessions[index].focusDay = Self.day(for: sessions[index].end, calendar: calendar)
            updated = true
        }
        return updated
    }

    func streak(at date: Date, calendar: Calendar = .current) -> Int {
        let days = Set(sessions.map { $0.focusDay ?? Self.day(for: $0.end, calendar: calendar) })
        var day = Self.day(for: date, calendar: calendar)
        if !days.contains(day) { day -= 1 }
        var count = 0
        while days.contains(day) {
            count += 1
            day -= 1
        }
        return count
    }
}

enum FocusBadge: Hashable, Identifiable {
    case sessions(FocusMilestone)
    case hours(Int)
    case streak(Int)
    case christmas2026
    case catalog(id: String, rule: Rule, target: Int)

    enum Rule: String {
        case sessions, hours, streak, date
    }

    // FocusHistory records the local civil day as a UTC day number, even after travel.
    static let christmasDay: Int = {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = utc.date(from: DateComponents(year: 2026, month: 12, day: 25))!
        return FocusHistory.day(for: date, calendar: utc)
    }()

    private static let bundled: [FocusBadge] = FocusMilestone.allCases.map(FocusBadge.sessions)
        + [1, 5, 25, 100].map(FocusBadge.hours)
        + [3, 7, 14, 30].map(FocusBadge.streak)
        + [.christmas2026]

    private static let bundledByID = Dictionary(uniqueKeysWithValues: bundled.map { ($0.id, $0) })

    static var all: [FocusBadge] {
        guard let catalog = ContentCatalog.current else { return bundled }
        return catalog.badges.compactMap { entry in
            guard let rule = Rule(rawValue: entry.rule) else { return nil }
            if let badge = bundledByID[entry.id], badge.rule == rule, badge.target == entry.target {
                return badge
            }
            return .catalog(id: entry.id, rule: rule, target: entry.target)
        }
    }

    var id: String {
        switch self {
        case .sessions, .hours, .streak: "\(rule.rawValue)-\(target)"
        case .christmas2026: "christmas-2026"
        case .catalog(let id, _, _): id
        }
    }

    var rule: Rule {
        switch self {
        case .sessions: .sessions
        case .hours: .hours
        case .streak: .streak
        case .christmas2026: .date
        case .catalog(_, let rule, _): rule
        }
    }

    var target: Int {
        switch self {
        case .sessions(let milestone): milestone.rawValue
        case .hours(let target), .streak(let target), .catalog(_, _, let target): target
        case .christmas2026: Self.christmasDay
        }
    }

    var catalogEntry: CatalogBadge? {
        ContentCatalog.current?.badges.first { $0.id == id }
    }

    var limitedDate: Date? {
        guard rule == .date else { return nil }
        return Date(timeIntervalSince1970: Double(target) * 86_400)
    }

    func limitedDateLabel(_ style: Date.FormatStyle.DateStyle) -> String? {
        guard let limitedDate else { return nil }
        var format = Date.FormatStyle(date: style, time: .omitted)
        format.timeZone = TimeZone(secondsFromGMT: 0)!
        return limitedDate.formatted(format)
    }
}

struct FocusAwards {
    let hours: Double
    let bestStreak: Int
    let latest: FocusBadge?
    private let total: Int
    private let earningSessions: [FocusBadge: FocusSession]
    private let badges: [FocusBadge]
    private let calendar: Calendar

    init(history: FocusHistory, total: Int, calendar: Calendar = .current) {
        self.total = total
        self.calendar = calendar
        let badges = FocusBadge.all
        self.badges = badges
        var seconds: TimeInterval = 0
        var longestStreak = 0
        var streakLengths: [Int: Int] = [:]
        var earned: [FocusBadge: FocusSession] = [:]
        var latestRecordedBadge: FocusBadge?

        // Lifetime numbers follow the start order of completed sessions.
        for session in history.sessions {
            seconds += session.duration
            let day = session.focusDay ?? FocusHistory.day(for: session.end, calendar: calendar)
            if streakLengths[day] == nil {
                // A session can fill a gap between recorded dates after travel.
                // Each run stores its full length at both ends.
                let before = streakLengths[day - 1, default: 0]
                let after = streakLengths[day + 1, default: 0]
                let length = before + 1 + after
                streakLengths[day] = length
                streakLengths[day - before] = length
                streakLengths[day + after] = length
                longestStreak = max(longestStreak, length)
            }

            var firstBadge: FocusBadge?
            for badge in badges where earned[badge] == nil {
                let reached: Bool
                switch badge.rule {
                case .sessions: reached = session.number == badge.target
                case .hours: reached = seconds >= Double(badge.target) * 3_600
                case .streak: reached = longestStreak >= badge.target
                case .date: reached = day == badge.target
                }
                if reached {
                    earned[badge] = session
                    firstBadge = firstBadge ?? badge
                }
            }
            latestRecordedBadge = firstBadge ?? latestRecordedBadge
        }

        hours = seconds / 3_600
        bestStreak = longestStreak
        earningSessions = earned
        latest = latestRecordedBadge ?? badges.filter { $0.rule == .sessions && $0.target <= total }
            .max { $0.target < $1.target }
    }

    func isEarned(_ badge: FocusBadge) -> Bool {
        if badge.rule == .sessions, total >= badge.target { return true }
        return earningSessions[badge] != nil
    }

    func session(for badge: FocusBadge) -> FocusSession? {
        earningSessions[badge]
    }

    var collection: [FocusBadge] {
        // Retire an unearned challenge once the window closes. Earned editions stay on display.
        let day = FocusHistory.day(for: .now, calendar: calendar)
        return badges.filter { $0.rule != .date || $0.target >= day || isEarned($0) }
    }

    func badges(for session: FocusSession) -> [FocusBadge] {
        badges.filter { earningSessions[$0]?.id == session.id }
    }
}

enum FocusPeriod: String, CaseIterable {
    case day = "Day", week = "Week", month = "Month", year = "Year"

    var title: String {
        switch self {
        case .day: return String(localized: "Day")
        case .week: return String(localized: "Week")
        case .month: return String(localized: "Month")
        case .year: return String(localized: "Year")
        }
    }

    var component: Calendar.Component {
        switch self {
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }

    var unit: Calendar.Component {
        switch self {
        case .day: return .hour
        case .week, .month: return .day
        case .year: return .month
        }
    }
}

struct FocusBucket: Identifiable {
    let interval: DateInterval
    var id: Date { interval.start }
    private(set) var sessions: [FocusSession] = []
    private(set) var duration: TimeInterval = 0
    private(set) var count = 0
    private(set) var tagDurations: [String?: TimeInterval] = [:]

    init(interval: DateInterval) {
        self.interval = interval
    }

    mutating func add(_ session: FocusSession, knownTagIDs: Set<String>? = nil) {
        // Half-open intervals split time at boundaries but count a completion exactly once.
        let seconds: TimeInterval
        if let intervals = session.focusIntervals {
            seconds = intervals.reduce(0) { $0 + ($1.intersection(with: interval)?.duration ?? 0) }
        } else {
            let start = max(interval.start, session.start)
            let end = min(interval.end, session.end)
            seconds = max(0, end.timeIntervalSince(start))
        }
        let finished = interval.start <= session.end && session.end < interval.end
        guard seconds > 0 || finished else { return }
        sessions.append(session)
        duration += seconds
        if finished { count += 1 }
        if seconds > 0 {
            tagDurations[session.resolvedTagID(in: knownTagIDs), default: 0] += seconds
        }
    }
}

struct FocusReport {
    let total: FocusBucket
    let buckets: [FocusBucket]

    init(history: FocusHistory, period: FocusPeriod, date: Date, calendar: Calendar = .current,
         tags: [FocusTag]? = nil) {
        let knownTagIDs = tags.map { Set($0.map(\.id)) }
        let interval = calendar.dateInterval(of: period.component, for: date)
            ?? DateInterval(start: calendar.startOfDay(for: date), duration: 86_400)
        var summary = FocusBucket(interval: interval)
        for session in history.sessions { summary.add(session, knownTagIDs: knownTagIDs) }
        total = summary

        // Calendar boundaries include missing and repeated hours on daylight-saving days.
        var parts: [FocusBucket] = []
        var start = interval.start
        while start < interval.end, let unit = calendar.dateInterval(of: period.unit, for: start) {
            let end = min(unit.end, interval.end)
            guard end > start else { break }
            var bucket = FocusBucket(interval: DateInterval(start: start, end: end))
            for session in summary.sessions { bucket.add(session, knownTagIDs: knownTagIDs) }
            parts.append(bucket)
            start = end
        }
        buckets = parts
    }
}

struct ProjectInsight: Identifiable {
    let tag: FocusTag?
    var id: String? { tag?.id }
    private(set) var thisWeek: TimeInterval = 0
    private(set) var lastWeek: TimeInterval = 0
    private(set) var hours = Array(repeating: TimeInterval.zero, count: 24)
    var peakDuration: TimeInterval { hours.max() ?? 0 }
    var peakHour: Int? {
        let duration = peakDuration
        return duration > 0 ? hours.firstIndex(of: duration) : nil
    }

    static func weekly(history: FocusHistory, tags: [FocusTag], in current: DateInterval, calendar: Calendar,
                       includeHours: Bool) -> [Self] {
        guard let previous = calendar.dateInterval(of: .weekOfYear, for: current.start.addingTimeInterval(-1))
        else { return [] }
        var rows: [String?: Self] = [:]
        for session in history.sessions where session.end > previous.start && session.start < current.end {
            let tag = tags.first { $0.id == session.tagID }
            let windows = session.focusIntervals ?? [DateInterval(start: session.start, end: session.end)]
            for window in windows where window.duration > 0 && window.end > previous.start && window.start < current.end {
                rows[tag?.id, default: Self(tag: tag)].add(window, current: current, previous: previous,
                                                          calendar: calendar, includeHours: includeHours)
            }
        }
        return rows.values.sorted {
            if $0.thisWeek != $1.thisWeek { return $0.thisWeek > $1.thisWeek }
            if $0.lastWeek != $1.lastWeek { return $0.lastWeek > $1.lastWeek }
            return ($0.tag?.name ?? "") < ($1.tag?.name ?? "")
        }
    }

    private mutating func add(_ window: DateInterval, current: DateInterval, previous: DateInterval,
                              calendar: Calendar, includeHours: Bool) {
        lastWeek += window.intersection(with: previous)?.duration ?? 0
        guard let focus = window.intersection(with: current) else { return }
        thisWeek += focus.duration
        guard includeHours else { return }
        // Split by local clock hours, combining both occurrences of a repeated hour.
        var start = focus.start
        while start < focus.end, let hour = calendar.dateInterval(of: .hour, for: start), hour.end > start {
            let end = min(hour.end, focus.end)
            hours[calendar.component(.hour, from: start)] += end.timeIntervalSince(start)
            start = end
        }
    }
}

// Save the timer and the session it just completed together. A relaunch can
// replay an expired countdown or restore its result, never both.
struct TimerArchive: Codable {
    let timer: TimerSnapshot
    let history: FocusHistory
    // These stay in the private app archive, separate from widget and Live Activity state.
    var projects: [FocusTag]?
    var selectedTagID: String?
    var preferences: FocusPreferences?
    var cloudAccount: Data?

    private static let legacyKey = "solem.timerSnapshot.v1"
    private static var url: URL {
        URL.applicationSupportDirectory.appending(path: "timer.json")
    }

    static func load() throws -> TimerArchive? {
        let decoder = JSONDecoder()
        if FileManager.default.fileExists(atPath: url.path) {
            return try decoder.decode(Self.self, from: Data(contentsOf: url))
        }
        guard let data = UserDefaults.standard.data(forKey: legacyKey) else { return nil }
        return try Self(timer: decoder.decode(TimerSnapshot.self, from: data), history: FocusHistory())
    }

    func save() throws {
        try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: Self.url, options: .atomic)
    }
}
