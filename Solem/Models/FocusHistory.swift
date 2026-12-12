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

    func thisWeek(at date: Date, calendar: Calendar = .current) -> [FocusSession] {
        sessions.filter { calendar.isDate($0.end, equalTo: date, toGranularity: .weekOfYear) }
    }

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
