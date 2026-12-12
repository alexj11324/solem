import Foundation

struct FocusSession: Codable, Identifiable {
    // The lifetime number includes sessions completed before detailed tracking.
    let id: Int
    let end: Date
    let duration: TimeInterval
    let theme: SolemTheme

    var start: Date { end.addingTimeInterval(-duration) }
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

    func streak(at date: Date, calendar: Calendar = .current) -> Int {
        let days = Set(sessions.map { calendar.startOfDay(for: $0.end) })
        var day = calendar.startOfDay(for: date)
        if !days.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }
}

enum FocusPeriod: String, CaseIterable {
    case day = "Day", week = "Week", month = "Month", year = "Year"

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
    private var themeTimes: [SolemTheme: TimeInterval] = [:]
    private(set) var theme: SolemTheme?

    init(interval: DateInterval) {
        self.interval = interval
    }

    mutating func add(_ session: FocusSession) {
        // Half-open intervals split time at boundaries but count a completion exactly once.
        let start = max(interval.start, session.start)
        let end = min(interval.end, session.end)
        let seconds = max(0, end.timeIntervalSince(start))
        let finished = interval.start <= session.end && session.end < interval.end
        guard seconds > 0 || finished else { return }
        sessions.append(session)
        duration += seconds
        if finished { count += 1 }
        themeTimes[session.theme, default: 0] += seconds
        if themeTimes[session.theme, default: 0] > (theme.flatMap { themeTimes[$0] } ?? 0) {
            theme = session.theme
        }
    }
}

struct FocusReport {
    let total: FocusBucket
    let buckets: [FocusBucket]

    init(history: FocusHistory, period: FocusPeriod, date: Date, calendar: Calendar = .current) {
        let interval = calendar.dateInterval(of: period.component, for: date)!
        var summary = FocusBucket(interval: interval)
        for session in history.sessions { summary.add(session) }
        total = summary

        // Calendar boundaries include missing and repeated hours on daylight-saving days.
        var parts: [FocusBucket] = []
        var start = interval.start
        while start < interval.end, let unit = calendar.dateInterval(of: period.unit, for: start) {
            let end = min(unit.end, interval.end)
            guard end > start else { break }
            var bucket = FocusBucket(interval: DateInterval(start: start, end: end))
            for session in summary.sessions { bucket.add(session) }
            parts.append(bucket)
            start = end
        }
        buckets = parts
    }
}

// Save the timer and the session it just completed together. A relaunch can
// replay an expired countdown or restore its result, never both.
struct TimerArchive: Codable {
    let timer: TimerSnapshot
    let history: FocusHistory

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
