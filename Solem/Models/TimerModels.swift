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

    func duration(using settings: PomodoroSettings) -> TimeInterval {
        switch self {
        case .focus: return TimeInterval(settings.focusMinutes * 60)
        case .shortBreak: return TimeInterval(settings.shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(settings.longBreakMinutes * 60)
        }
    }
}

enum SolemTheme: String, Codable, CaseIterable, Identifiable {
    case dusk
    case flutedGlass
    case water
    case dithering
    case liquidMetal
    case meshGradient
    case godRays
    case warp
    case dotOrbit
    case neuroNoise
    case simplexNoise
    case swirl
    case metaballs

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dusk: return "Dusk"
        case .flutedGlass: return "Fluted Glass"
        case .water: return "Water"
        case .dithering: return "Botanical Dithering"
        case .liquidMetal: return "Liquid Metal"
        case .meshGradient: return "Mesh Gradient"
        case .godRays: return "God Rays"
        case .warp: return "Warp"
        case .dotOrbit: return "Dot Orbit"
        case .neuroNoise: return "Neuro Noise"
        case .simplexNoise: return "Simplex Noise"
        case .swirl: return "Swirl"
        case .metaballs: return "Metaballs"
        }
    }

    var shaderFunctionName: String {
        rawValue + "Fragment"
    }

    var isDark: Bool {
        switch self {
        case .dusk, .godRays, .neuroNoise, .swirl: return true
        default: return false
        }
    }

    var foreground: Color {
        switch self {
        case .flutedGlass, .dotOrbit: return Color(red: 0.22, green: 0.13, blue: 0.07)
        case .water: return Color(red: 0.06, green: 0.22, blue: 0.27)
        case .dithering: return Color(red: 0.10, green: 0.20, blue: 0.07)
        case .meshGradient, .warp, .metaballs: return Color(red: 0.16, green: 0.08, blue: 0.21)
        case .liquidMetal, .simplexNoise: return Color(red: 0.13, green: 0.13, blue: 0.14)
        default: return .white
        }
    }

    var accent: Color {
        switch self {
        case .dusk: return Color(red: 1.0, green: 0.57, blue: 0.41)
        case .flutedGlass: return Color(red: 0.78, green: 0.31, blue: 0.02)
        case .water: return Color(red: 0.10, green: 0.48, blue: 0.56)
        case .dithering: return Color(red: 0.24, green: 0.40, blue: 0.12)
        case .liquidMetal: return Color(red: 0.30, green: 0.30, blue: 0.32)
        case .meshGradient, .metaballs: return Color(red: 0.69, green: 0.22, blue: 0.43)
        case .godRays, .neuroNoise: return Color(red: 0.16, green: 0.67, blue: 0.72)
        case .warp, .swirl: return Color(red: 0.55, green: 0.37, blue: 0.85)
        case .dotOrbit: return Color(red: 0.75, green: 0.34, blue: 0.15)
        case .simplexNoise: return Color(red: 0.15, green: 0.40, blue: 0.55)
        }
    }

    var base: Color {
        switch self {
        case .dusk: return Color(red: 0.46, green: 0.32, blue: 0.37)
        case .flutedGlass: return Color(red: 0.96, green: 0.91, blue: 0.82)
        case .water: return Color(red: 0.70, green: 0.89, blue: 0.91)
        case .dithering: return Color(red: 0.84, green: 0.90, blue: 0.58)
        case .liquidMetal: return Color(red: 0.77, green: 0.77, blue: 0.76)
        case .meshGradient, .metaballs: return Color(red: 0.98, green: 0.78, blue: 0.77)
        case .godRays: return Color(red: 0.04, green: 0.18, blue: 0.24)
        case .warp: return Color(red: 0.82, green: 0.74, blue: 0.98)
        case .dotOrbit: return Color(red: 0.98, green: 0.93, blue: 0.82)
        case .neuroNoise: return Color(red: 0.05, green: 0.17, blue: 0.17)
        case .simplexNoise: return Color(red: 0.71, green: 0.85, blue: 0.94)
        case .swirl: return Color(red: 0.19, green: 0.11, blue: 0.32)
        }
    }

    var fallbackUIColor: UIColor {
        UIColor(base)
    }
}

struct PomodoroSettings: Codable, Equatable {
    static let focusRange = 5...180

    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var sessionsBeforeLongBreak = 4
    var autoStartBreaks = true
    var autoStartFocus = false
    var soundAndHaptics = true
    var theme = SolemTheme.dusk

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
