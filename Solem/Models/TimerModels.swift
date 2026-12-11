import SwiftUI

enum TimerMode: String, Codable, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return "Focus"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        }
    }

    var compactTitle: String {
        switch self {
        case .focus: return "Focus"
        case .shortBreak: return "Short"
        case .longBreak: return "Long"
        }
    }

    func duration(using settings: PomodoroSettings) -> TimeInterval {
        switch self {
        case .focus: return TimeInterval(settings.focusMinutes * 60)
        case .shortBreak: return TimeInterval(settings.shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(settings.longBreakMinutes * 60)
        }
    }
}

enum SolemTheme: String, Codable, CaseIterable, Identifiable {
    case flutedGlass
    case water
    case dithering
    case liquidMetal

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .flutedGlass: return "Fluted Glass"
        case .water: return "Water"
        case .dithering: return "Botanical Dithering"
        case .liquidMetal: return "Liquid Metal"
        }
    }

    var shortName: String {
        switch self {
        case .flutedGlass: return "Fluted"
        case .water: return "Water"
        case .dithering: return "Dithering"
        case .liquidMetal: return "Metal"
        }
    }

    var shaderFunctionName: String {
        switch self {
        case .flutedGlass: return "flutedGlassFragment"
        case .water: return "waterFragment"
        case .dithering: return "ditheringFragment"
        case .liquidMetal: return "liquidMetalFragment"
        }
    }

    var foreground: Color {
        switch self {
        case .flutedGlass: return Color(red: 0.22, green: 0.13, blue: 0.07)
        case .water: return Color(red: 0.06, green: 0.22, blue: 0.27)
        case .dithering: return Color(red: 0.10, green: 0.20, blue: 0.07)
        case .liquidMetal: return Color(red: 0.13, green: 0.13, blue: 0.14)
        }
    }

    var secondaryForeground: Color {
        foreground.opacity(0.66)
    }

    var accent: Color {
        switch self {
        case .flutedGlass: return Color(red: 0.78, green: 0.31, blue: 0.02)
        case .water: return Color(red: 0.10, green: 0.48, blue: 0.56)
        case .dithering: return Color(red: 0.24, green: 0.40, blue: 0.12)
        case .liquidMetal: return Color(red: 0.30, green: 0.30, blue: 0.32)
        }
    }

    var base: Color {
        switch self {
        case .flutedGlass: return Color(red: 0.96, green: 0.91, blue: 0.82)
        case .water: return Color(red: 0.70, green: 0.89, blue: 0.91)
        case .dithering: return Color(red: 0.84, green: 0.90, blue: 0.58)
        case .liquidMetal: return Color(red: 0.77, green: 0.77, blue: 0.76)
        }
    }

    var fallbackUIColor: UIColor {
        UIColor(base)
    }
}

struct PomodoroSettings: Codable, Equatable {
    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var sessionsBeforeLongBreak = 4
    var autoStartBreaks = true
    var autoStartFocus = false
    var soundAndHaptics = true
    var theme = SolemTheme.flutedGlass

    static let defaults = PomodoroSettings()
}

struct TimerSnapshot: Codable {
    var mode: TimerMode
    var remaining: TimeInterval
    var endDate: Date?
    var isRunning: Bool
    var hasStarted: Bool
    var completedFocusSessions: Int
}
