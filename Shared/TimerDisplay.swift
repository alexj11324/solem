import ActivityKit
import Foundation

// Dates let WidgetKit and ActivityKit advance the clock without waking Solem each second.
struct TimerDisplay: Codable, Hashable {
    enum Clock: Codable, Hashable {
        case ready(seconds: Int)
        case countdown(start: Date, end: Date)
        case elapsed(since: Date)
        case paused(seconds: Int)
        case complete
    }

    let mode: TimerMode
    let clock: Clock
    // Snapshots and Live Activities created before theme sync omit this field.
    let theme: SolemTheme?
    var catalogRevision: String?
    var isIntervalSession: Bool?

    static let kind = "SolemTimer"
    static let presets = [15, 25, 50, PomodoroSettings.unlimited]
    static let initial = TimerDisplay(
        mode: .focus,
        clock: .ready(seconds: PomodoroSettings.defaults.focusMinutes * 60),
        theme: PomodoroSettings.defaults.theme
    )

    var completed: TimerDisplay {
        TimerDisplay(mode: mode, clock: .complete, theme: theme, catalogRevision: catalogRevision,
                     isIntervalSession: isIntervalSession)
    }

    static var sharedURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.alexj11324.solem")?
            .appendingPathComponent("timer-display.json")
    }

    var deadline: Date? {
        if case .countdown(_, let end) = clock { return end }
        return nil
    }

    var sessionTitle: String {
        if case .complete = clock, mode != .focus { return "Time to focus" }
        return isIntervalSession == true ? "Intervals" : mode.title
    }

    var title: String {
        switch clock {
        case .complete: return mode == .focus ? "\(sessionTitle) complete" : sessionTitle
        case .paused: return "\(sessionTitle) paused"
        case .elapsed: return "Unlimited focus"
        default: return sessionTitle
        }
    }

    var symbol: String {
        switch clock {
        case .complete: return "checkmark"
        case .paused: return "pause.fill"
        case .elapsed: return "infinity"
        default:
            switch mode {
            case .focus: return "sun.horizon.fill"
            case .shortBreak: return "cup.and.saucer.fill"
            case .longBreak: return "leaf.fill"
            }
        }
    }

    var tapURL: URL? {
        if case .ready = clock { return URL(string: "solem://start/\(mode.rawValue)") }
        return URL(string: "solem://timer")
    }
}

struct SolemActivity: ActivityAttributes {
    typealias ContentState = TimerDisplay
}
