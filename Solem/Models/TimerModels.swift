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
    case simplexNoise
    case amberSun
    case paperTexture
    case flutedGlass
    case water
    case imageDithering
    case halftoneDots
    case halftoneCmyk
    case lensDistortion
    case heatmap
    case liquidMetal
    case gemSmoke
    case meshGradient
    case staticMeshGradient
    case staticRadialGradient
    case dithering = "sphereDithering" // Persisted identifier from the original sphere preset.
    case grainGradient
    case dotOrbit
    case dotGrid
    case warp
    case spiral
    case swirl
    case waves
    case neuroNoise
    case perlinNoise
    case voronoi
    case pulsingBorder
    case metaballs
    case colorPanels
    case smokeRing
    case godRays
    case dusk

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        // Earlier versions stored the botanical theme as "dithering".
        let value = try decoder.singleValueContainer().decode(String.self)
        self = value == "dithering" ? .imageDithering : SolemTheme(rawValue: value) ?? PomodoroSettings.defaults.theme
    }

    var displayName: String {
        switch self {
        case .dusk: return "Dusk"
        case .amberSun: return "Amber Sun"
        case .paperTexture: return "Paper Texture"
        case .flutedGlass: return "Fluted Glass"
        case .water: return "Water"
        case .imageDithering: return "Image Dithering"
        case .halftoneDots: return "Halftone Dots"
        case .halftoneCmyk: return "Halftone CMYK"
        case .lensDistortion: return "Lens Distortion"
        case .heatmap: return "Heatmap"
        case .liquidMetal: return "Liquid Metal"
        case .gemSmoke: return "Gem Smoke"
        case .meshGradient: return "Mesh Gradient"
        case .staticMeshGradient: return "Static Mesh Gradient"
        case .staticRadialGradient: return "Static Radial Gradient"
        case .dithering: return "Dithering"
        case .grainGradient: return "Grain Gradient"
        case .dotOrbit: return "Dot Orbit"
        case .dotGrid: return "Dot Grid"
        case .warp: return "Warp"
        case .spiral: return "Spiral"
        case .swirl: return "Swirl"
        case .waves: return "Waves"
        case .neuroNoise: return "Neuro Noise"
        case .perlinNoise: return "Perlin Noise"
        case .simplexNoise: return "Simplex Noise"
        case .voronoi: return "Voronoi"
        case .pulsingBorder: return "Pulsing Border"
        case .metaballs: return "Metaballs"
        case .colorPanels: return "Color Panels"
        case .smokeRing: return "Smoke Ring"
        case .godRays: return "God Rays"
        }
    }

    var shaderFunctionName: String {
        self == .dithering ? "ditheringFragment" : rawValue + "Fragment"
    }

    var isAnimated: Bool {
        switch self {
        case .paperTexture, .flutedGlass, .imageDithering, .halftoneDots, .halftoneCmyk, .lensDistortion,
             .staticMeshGradient, .staticRadialGradient, .dotGrid, .waves:
            return false
        default: return true
        }
    }

    var isDark: Bool {
        switch self {
        case .amberSun, .paperTexture, .flutedGlass, .water, .imageDithering, .halftoneDots, .halftoneCmyk,
             .lensDistortion, .liquidMetal, .gemSmoke, .meshGradient, .staticMeshGradient, .simplexNoise, .voronoi:
            return false
        default: return true
        }
    }

    var foreground: Color { isDark ? .white : .black }

    var accent: Color {
        switch self {
        case .dusk: return Color(red: 1.0, green: 0.57, blue: 0.41)
        case .meshGradient, .staticMeshGradient, .swirl, .simplexNoise: return .pink
        case .water, .dithering, .neuroNoise, .spiral, .staticRadialGradient: return .blue
        case .amberSun, .dotOrbit, .waves, .voronoi, .metaballs: return .orange
        case .smokeRing, .dotGrid, .liquidMetal, .halftoneDots, .gemSmoke: return .gray
        default: return .purple
        }
    }

    var base: Color {
        switch self {
        case .dusk: return Color(red: 0.46, green: 0.32, blue: 0.37)
        case .amberSun: return Color(red: 0.98, green: 0.95, blue: 0.92)
        case .meshGradient, .staticMeshGradient: return Color(red: 0.88, green: 0.76, blue: 1)
        case .simplexNoise: return Color(red: 1, green: 0.82, blue: 0.88)
        case .voronoi: return Color(red: 1, green: 0.90, blue: 0.24)
        default: return isDark ? .black : .white
        }
    }

    var fallbackUIColor: UIColor {
        UIColor(base)
    }
}

struct PomodoroSettings: Codable, Equatable {
    static let focusRange = 5...180
    static let unlimited = 0

    static func adjustedFocus(_ minutes: Int, by step: Int) -> Int {
        let next = minutes + step
        if next < focusRange.lowerBound {
            return step > 0 ? focusRange.lowerBound : unlimited
        }
        return min(next, focusRange.upperBound)
    }

    var breakSummary: String {
        if sessionsBeforeLongBreak == 1 {
            return "Take a \(longBreakMinutes)-minute long break after every focus session."
        }
        return "Take a \(shortBreakMinutes)-minute break after each focus session. Every \(sessionsBeforeLongBreak) sessions, take \(longBreakMinutes) minutes instead."
    }

    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var sessionsBeforeLongBreak = 4
    var autoStartBreaks = true
    var autoStartFocus = false
    var soundAndHaptics = true
    var theme = SolemTheme.simplexNoise

    static let defaults = PomodoroSettings()
}

struct TimerSnapshot: Codable {
    var mode: TimerMode
    var remaining: TimeInterval
    var endDate: Date?
    var countUpStart: Date?
    var sessionDuration: TimeInterval?
    var isRunning: Bool
    var hasStarted: Bool
    var completedFocusSessions: Int
}
