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
    var soundName: String? = nil

    static let kind = "SolemTimer"
    static let presets = [15, 25, 50, FocusSettings.unlimited]
    static let initial = TimerDisplay(
        mode: .focus,
        clock: .ready(seconds: FocusSettings.defaults.focusMinutes * 60),
        theme: FocusSettings.defaults.theme
    )

    var completed: TimerDisplay {
        TimerDisplay(mode: mode, clock: .complete, theme: theme, catalogRevision: catalogRevision, soundName: nil)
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
        if case .complete = clock, mode != .focus { return String(localized: "Time to focus") }
        return mode.title
    }

    var title: String {
        switch clock {
        case .complete: return mode == .focus ? String(localized: "\(sessionTitle) complete") : sessionTitle
        case .paused: return String(localized: "\(sessionTitle) · Paused")
        case .elapsed:
            if let soundName { return String(localized: "\(soundName) · Focusing") }
            return String(localized: "Unlimited focus")
        case .countdown:
            if mode == .focus, let soundName { return String(localized: "\(soundName) · Focusing") }
            return sessionTitle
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
