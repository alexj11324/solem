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

    func duration(using settings: FocusSettings) -> TimeInterval {
        switch self {
        case .focus: return TimeInterval(settings.focusMinutes * 60)
        case .shortBreak: return TimeInterval(settings.shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(settings.longBreakMinutes * 60)
        }
    }
}

struct SolemTheme: RawRepresentable, Codable, CaseIterable, Identifiable, Hashable {
    let rawValue: String

    static let simplexNoise = Self(engine: .simplexNoise)
    static let amberSun = Self(engine: .amberSun)
    static let paperTexture = Self(engine: .paperTexture)
    static let flutedGlass = Self(engine: .flutedGlass)
    static let water = Self(engine: .water)
    static let imageDithering = Self(engine: .imageDithering)
    static let halftoneDots = Self(engine: .halftoneDots)
    static let halftoneCmyk = Self(engine: .halftoneCmyk)
    static let lensDistortion = Self(engine: .lensDistortion)
    static let heatmap = Self(engine: .heatmap)
    static let liquidMetal = Self(engine: .liquidMetal)
    static let gemSmoke = Self(engine: .gemSmoke)
    static let meshGradient = Self(engine: .meshGradient)
    static let staticMeshGradient = Self(engine: .staticMeshGradient)
    static let staticRadialGradient = Self(engine: .staticRadialGradient)
    static let dithering = Self(engine: .dithering)
    static let grainGradient = Self(engine: .grainGradient)
    static let dotOrbit = Self(engine: .dotOrbit)
    static let dotGrid = Self(engine: .dotGrid)
    static let warp = Self(engine: .warp)
    static let spiral = Self(engine: .spiral)
    static let swirl = Self(engine: .swirl)
    static let waves = Self(engine: .waves)
    static let neuroNoise = Self(engine: .neuroNoise)
    static let perlinNoise = Self(engine: .perlinNoise)
    static let voronoi = Self(engine: .voronoi)
    static let pulsingBorder = Self(engine: .pulsingBorder)
    static let metaballs = Self(engine: .metaballs)
    static let colorPanels = Self(engine: .colorPanels)
    static let smokeRing = Self(engine: .smokeRing)
    static let godRays = Self(engine: .godRays)
    static let dusk = Self(engine: .dusk)

    private static let bundledThemes = SolemThemeEngine.allCases.map(Self.init(engine:))

    static var allCases: [Self] {
        guard let catalog = ContentCatalog.current else { return bundledThemes }
        let themes = catalog.themes.compactMap { entry -> Self? in
            guard SolemThemeEngine(rawValue: entry.engine) != nil else { return nil }
            return Self(id: entry.id)
        }
        return themes.isEmpty ? bundledThemes : themes
    }

    var id: String { rawValue }

    init?(rawValue: String) {
        guard SolemThemeEngine(rawValue: rawValue) != nil ||
                ContentCatalog.current?.themes.contains(where: { $0.id == rawValue }) == true else { return nil }
        self.init(id: rawValue)
    }

    private init(id: String) {
        rawValue = id
    }

    private init(engine: SolemThemeEngine) {
        self.init(id: engine.rawValue)
    }

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        // Earlier versions stored the botanical theme as "dithering".
        // Preserve remote IDs in settings and history even when the catalog is unavailable.
        self = value == "dithering" ? .imageDithering : Self(id: value)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    func catalogEntry(in catalog: ContentCatalog?) -> CatalogTheme? {
        catalog?.themes.first { $0.id == rawValue }
    }

    func engine(in catalog: ContentCatalog?) -> SolemThemeEngine {
        if let entry = catalogEntry(in: catalog), let engine = SolemThemeEngine(rawValue: entry.engine) {
            return engine
        }
        return SolemThemeEngine(rawValue: rawValue) ?? .simplexNoise
    }

    var engine: SolemThemeEngine { engine(in: ContentCatalog.current) }
    var displayName: String {
        let catalog = ContentCatalog.current
        return catalogEntry(in: catalog)?.title ?? engine(in: catalog).displayName
    }
    var isDark: Bool {
        let catalog = ContentCatalog.current
        return catalogEntry(in: catalog)?.dark ?? engine(in: catalog).isDark
    }
    var foreground: Color { isDark ? .white : .black }
    var base: Color { isDark == engine.isDark ? engine.base : (isDark ? .black : .white) }
    var fallbackUIColor: UIColor { UIColor(base) }

    var accent: Color {
        let catalog = ContentCatalog.current
        guard let accent = catalogEntry(in: catalog)?.accent else { return engine(in: catalog).accent }
        return Self.color(rgb: accent)
    }

    static func color(rgb: UInt32) -> Color {
        Color(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
}

extension SolemThemeEngine {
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
        case .staticMeshGradient: return "Flowing Mesh"
        case .staticRadialGradient: return "Radial Gradient"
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

    var isDark: Bool {
        switch self {
        case .amberSun, .paperTexture, .flutedGlass, .water, .halftoneCmyk,
             .liquidMetal, .gemSmoke, .meshGradient, .staticMeshGradient, .simplexNoise, .voronoi:
            return false
        default: return true
        }
    }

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
}

struct FocusSettings: Codable, Equatable {
    static let minimumFocusMinutes = 5
    static let focusRange = minimumFocusMinutes...180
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
            return "Solem offers a \(longBreakMinutes)-minute break after each focus session."
        }
        return "Breaks last \(shortBreakMinutes) min. Every \(sessionsBeforeLongBreak) sessions, your break lasts \(longBreakMinutes) min."
    }

    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var sessionsBeforeLongBreak = 4
    var soundAndHaptics = true
    var theme = SolemTheme.simplexNoise
    var keepScreenOnDuringFocus = true

    static let defaults = FocusSettings()

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        focusMinutes = try values.decode(Int.self, forKey: .focusMinutes)
        shortBreakMinutes = try values.decode(Int.self, forKey: .shortBreakMinutes)
        longBreakMinutes = try values.decode(Int.self, forKey: .longBreakMinutes)
        sessionsBeforeLongBreak = try values.decode(Int.self, forKey: .sessionsBeforeLongBreak)
        soundAndHaptics = try values.decode(Bool.self, forKey: .soundAndHaptics)
        theme = try values.decode(SolemTheme.self, forKey: .theme)
        keepScreenOnDuringFocus = try values.decodeIfPresent(Bool.self, forKey: .keepScreenOnDuringFocus)
            ?? Self.defaults.keepScreenOnDuringFocus
    }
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
    var repeats: Bool?
    var repeatFocusDuration: TimeInterval?
    var breakSessionID: String?
    var focusIntervals: [DateInterval]?
    var focusStartedAt: Date?
}

// Old timers kept a single deadline across multiple phases. Running timers already
// saved their actual work windows. A paused timer saved only the current phase's
// remaining seconds, so fold in its future work before dropping the old schedule.
extension TimerSnapshot {
    private enum LegacyKey: String, CodingKey { case schedule = "intervalPlan" }

    private struct LegacySchedule: Decodable {
        struct Step: Decodable {
            let mode: TimerMode
            let duration: TimeInterval
        }
        let currentIndex: Int
        let phases: [Step]
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        mode = try values.decode(TimerMode.self, forKey: .mode)
        remaining = try values.decode(TimeInterval.self, forKey: .remaining)
        endDate = try values.decodeIfPresent(Date.self, forKey: .endDate)
        countUpStart = try values.decodeIfPresent(Date.self, forKey: .countUpStart)
        sessionDuration = try values.decodeIfPresent(TimeInterval.self, forKey: .sessionDuration)
        isRunning = try values.decode(Bool.self, forKey: .isRunning)
        hasStarted = try values.decode(Bool.self, forKey: .hasStarted)
        completedFocusSessions = try values.decode(Int.self, forKey: .completedFocusSessions)
        repeats = try values.decodeIfPresent(Bool.self, forKey: .repeats)
        repeatFocusDuration = try values.decodeIfPresent(TimeInterval.self, forKey: .repeatFocusDuration)
        breakSessionID = try values.decodeIfPresent(String.self, forKey: .breakSessionID)
        focusIntervals = try values.decodeIfPresent([DateInterval].self, forKey: .focusIntervals)
        focusStartedAt = try values.decodeIfPresent(Date.self, forKey: .focusStartedAt)

        let legacy = try decoder.container(keyedBy: LegacyKey.self)
        guard let schedule = try legacy.decodeIfPresent(LegacySchedule.self, forKey: .schedule),
              schedule.phases.indices.contains(schedule.currentIndex) else { return }
        mode = .focus
        guard !isRunning || endDate == nil else { return }
        isRunning = false
        if schedule.phases[schedule.currentIndex].mode != .focus { remaining = 0 }
        for step in schedule.phases.dropFirst(schedule.currentIndex + 1) where step.mode == .focus {
            remaining += step.duration
        }
        sessionDuration = (focusIntervals?.reduce(0) { $0 + $1.duration } ?? 0) + remaining
    }
}
