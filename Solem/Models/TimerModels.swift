import SwiftUI

enum TimerMode: String, Codable, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return String(localized: "Focus")
        case .shortBreak: return String(localized: "Short Break")
        case .longBreak: return String(localized: "Long Break")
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

    static let tidalDots = Self(engine: .tidalDots)
    static let eclipseMist = Self(engine: .eclipseMist)
    static let nocturneGrain = Self(engine: .nocturneGrain)
    static let architecturalGlass = Self(engine: .architecturalGlass)
    static let celadonArc = Self(engine: .celadonArc)
    static let brushedTitanium = Self(engine: .brushedTitanium)
    static let tideOcean = Self(engine: .tideOcean)
    static let rainWindow = Self(engine: .rainWindow)
    static let silentSnow = Self(engine: .silentSnow)
    static let mountainMist = Self(engine: .mountainMist)
    static let obsidian = Self(engine: .obsidian)
    static let alabaster = Self(engine: .alabaster)
    static let sageMist = Self(engine: .sageMist)
    static let midnightSlate = Self(engine: .midnightSlate)
    static let warmEspresso = Self(engine: .warmEspresso)
    static let windowLight = Self(engine: .windowLight)
    static let solarHorizon = Self(engine: .solarHorizon)
    static let silkRibbon = Self(engine: .silkRibbon)
    static let zenRipple = Self(engine: .zenRipple)
    static let breatheHalo = Self(engine: .breatheHalo)
    static let warmPrism = Self(engine: .warmPrism)
    static let simplexNoise = Self(engine: .simplexNoise)
    static let auroraSilk = Self(engine: .auroraSilk)
    static let bokehDrift = Self(engine: .bokehDrift)
    static let curlInk = Self(engine: .curlInk)
    static let solarCaustics = Self(engine: .solarCaustics)
    static let moltenGlass = Self(engine: .moltenGlass)
    static let velvetContour = Self(engine: .velvetContour)
    static let prismMist = Self(engine: .prismMist)
    static let nebulaDrift = Self(engine: .nebulaDrift)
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

    private static let bundledThemes = SolemThemeEngine.allCases
        .filter(\.isFocusCurated)
        .map(Self.init(engine:))

    static var allCases: [Self] {
        guard let catalog = ContentCatalog.current else { return bundledThemes }
        let remoteThemes = catalog.themes.compactMap { entry -> Self? in
            guard let engine = SolemThemeEngine(rawValue: entry.engine), engine.isFocusCurated else { return nil }
            return Self(id: entry.id)
        }
        guard !remoteThemes.isEmpty else { return bundledThemes }
        let remoteIDs = Set(remoteThemes.map(\.id))
        let localOnly = bundledThemes.filter { !remoteIDs.contains($0.id) }
        return localOnly + remoteThemes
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
        case .tidalDots: return String(localized: "Tidal Dots")
        case .eclipseMist: return String(localized: "Eclipse Mist")
        case .nocturneGrain: return String(localized: "Nocturne Grain")
        case .architecturalGlass: return String(localized: "Architectural Glass")
        case .celadonArc: return String(localized: "Celadon Arc")
        case .brushedTitanium: return String(localized: "Brushed Titanium")
        case .tideOcean: return String(localized: "Dusk Ocean")
        case .rainWindow: return String(localized: "Rainy Window")
        case .silentSnow: return String(localized: "Silent Forest")
        case .mountainMist: return String(localized: "Morning Mist")
        case .obsidian: return String(localized: "Obsidian")
        case .alabaster: return String(localized: "Alabaster")
        case .sageMist: return String(localized: "Sage")
        case .midnightSlate: return String(localized: "Midnight Slate")
        case .warmEspresso: return String(localized: "Warm Espresso")
        case .windowLight: return String(localized: "Window Light")
        case .solarHorizon: return String(localized: "Solar Horizon")
        case .silkRibbon: return String(localized: "Silk Ribbon")
        case .zenRipple: return String(localized: "Zen Ripple")
        case .breatheHalo: return String(localized: "Breathing Halo")
        case .warmPrism: return String(localized: "Warm Prism")
        case .dusk: return String(localized: "Dusk")
        case .auroraSilk: return String(localized: "Aurora Silk")
        case .bokehDrift: return String(localized: "Bokeh Drift")
        case .curlInk: return String(localized: "Curl Ink")
        case .solarCaustics: return String(localized: "Solar Caustics")
        case .moltenGlass: return String(localized: "Molten Glass")
        case .velvetContour: return String(localized: "Velvet Contour")
        case .prismMist: return String(localized: "Prism Mist")
        case .nebulaDrift: return String(localized: "Nebula Drift")
        case .amberSun: return String(localized: "Amber Sun")
        case .paperTexture: return String(localized: "Paper Texture")
        case .flutedGlass: return String(localized: "Fluted Glass")
        case .water: return String(localized: "Water")
        case .imageDithering: return String(localized: "Image Dithering")
        case .halftoneDots: return String(localized: "Halftone Dots")
        case .halftoneCmyk: return String(localized: "Halftone CMYK")
        case .lensDistortion: return String(localized: "Lens Distortion")
        case .heatmap: return String(localized: "Heatmap")
        case .liquidMetal: return String(localized: "Liquid Metal")
        case .gemSmoke: return String(localized: "Gem Smoke")
        case .meshGradient: return String(localized: "Mesh Gradient")
        case .staticMeshGradient: return String(localized: "Flowing Mesh")
        case .staticRadialGradient: return String(localized: "Radial Gradient")
        case .dithering: return String(localized: "Dithering")
        case .grainGradient: return String(localized: "Grain Gradient")
        case .dotOrbit: return String(localized: "Dot Orbit")
        case .dotGrid: return String(localized: "Dot Grid")
        case .warp: return String(localized: "Warp")
        case .spiral: return String(localized: "Spiral")
        case .swirl: return String(localized: "Swirl")
        case .waves: return String(localized: "Waves")
        case .neuroNoise: return String(localized: "Neuro Noise")
        case .perlinNoise: return String(localized: "Perlin Noise")
        case .simplexNoise: return String(localized: "Simplex Noise")
        case .voronoi: return String(localized: "Voronoi")
        case .pulsingBorder: return String(localized: "Pulsing Border")
        case .metaballs: return String(localized: "Metaballs")
        case .colorPanels: return String(localized: "Color Panels")
        case .smokeRing: return String(localized: "Smoke Ring")
        case .godRays: return String(localized: "God Rays")
        }
    }

    var shaderFunctionName: String {
        self == .dithering ? "ditheringFragment" : rawValue + "Fragment"
    }

    var isDark: Bool {
        switch self {
        case .celadonArc, .alabaster, .sageMist, .windowLight, .amberSun, .paperTexture, .flutedGlass, .water, .halftoneCmyk,
             .liquidMetal, .gemSmoke, .meshGradient, .staticMeshGradient, .simplexNoise, .voronoi,
             .curlInk, .prismMist:
            return false
        default: return true
        }
    }

    var accent: Color {
        switch self {
        case .dusk, .solarHorizon, .warmPrism, .warmEspresso, .tideOcean, .nocturneGrain: return Color(red: 0.88, green: 0.66, blue: 0.46)
        case .auroraSilk, .solarCaustics, .warp, .simplexNoise, .meshGradient, .imageDithering,
             .silkRibbon, .zenRipple, .breatheHalo, .sageMist, .rainWindow, .mountainMist,
             .tidalDots, .celadonArc, .architecturalGlass: return .teal
        case .bokehDrift, .moltenGlass, .velvetContour, .amberSun: return .orange
        case .water, .dithering, .neuroNoise, .staticRadialGradient, .nebulaDrift, .midnightSlate, .silentSnow: return .blue
        case .eclipseMist, .brushedTitanium, .obsidian, .alabaster, .windowLight, .curlInk, .prismMist, .smokeRing, .dotGrid, .liquidMetal, .halftoneDots, .gemSmoke: return .gray
        default: return .teal
        }
    }

    var base: Color {
        switch self {
        case .celadonArc: return Color(red: 0.94, green: 0.93, blue: 0.90)
        case .obsidian: return Color(red: 0.03, green: 0.03, blue: 0.04)
        case .alabaster: return Color(red: 0.94, green: 0.93, blue: 0.90)
        case .sageMist: return Color(red: 0.84, green: 0.87, blue: 0.84)
        case .midnightSlate: return Color(red: 0.07, green: 0.10, blue: 0.14)
        case .warmEspresso: return Color(red: 0.09, green: 0.07, blue: 0.06)
        case .windowLight: return Color(red: 0.89, green: 0.86, blue: 0.81)
        case .dusk: return Color(red: 0.46, green: 0.32, blue: 0.37)
        case .amberSun: return Color(red: 0.98, green: 0.95, blue: 0.92)
        case .meshGradient: return Color(red: 0.85, green: 0.90, blue: 0.89)
        case .simplexNoise: return Color(red: 0.88, green: 0.91, blue: 0.89)
        case .curlInk: return Color(red: 0.95, green: 0.94, blue: 0.91)
        case .prismMist: return Color(red: 0.95, green: 0.95, blue: 0.97)
        default: return isDark ? .black : .white
        }
    }
}

enum FocusSoundscapeCategory: String, CaseIterable, Identifiable {
    case music
    case nature

    var id: String { rawValue }
    var title: String {
        switch self {
        case .music: return String(localized: "Classical")
        case .nature: return String(localized: "Nature & Ambience")
        }
    }
}

enum FocusSoundscape: String, Codable, CaseIterable, Identifiable, Hashable {
    case off
    // Piano & Music
    case pianoSatie
    case pianoClair
    case pianoNocturne
    case pianoReverie
    case pianoChopin18
    case pianoChopin16
    case acousticSatie
    // Nature & Ambience
    case lightRain
    case rainWindow
    case oceanWaves
    case windTrees
    case riverStream
    case campfire
    case quietLibrary
    case brownNoise

    var id: String { rawValue }

    var category: FocusSoundscapeCategory? {
        switch self {
        case .off:
            return nil
        case .pianoSatie, .pianoClair, .pianoNocturne, .pianoReverie,
             .pianoChopin18, .pianoChopin16, .acousticSatie:
            return .music
        case .lightRain, .rainWindow, .oceanWaves, .windTrees,
             .riverStream, .campfire, .quietLibrary, .brownNoise:
            return .nature
        }
    }

    var displayName: String {
        switch self {
        case .off: return String(localized: "Silent")
        case .pianoSatie: return String(localized: "Still Piano")
        case .pianoClair: return String(localized: "Clair de Lune")
        case .pianoNocturne: return String(localized: "Dusk Piano")
        case .pianoReverie: return String(localized: "Rêverie")
        case .pianoChopin18: return String(localized: "Evening Nocturne")
        case .pianoChopin16: return String(localized: "Velvet Nocturne")
        case .acousticSatie: return String(localized: "Acoustic Gymnopédie")
        case .lightRain: return String(localized: "Light Rain")
        case .rainWindow: return String(localized: "Rain on Glass")
        case .oceanWaves: return String(localized: "Ocean Waves")
        case .windTrees: return String(localized: "Forest Wind")
        case .riverStream: return String(localized: "Forest Stream")
        case .campfire: return String(localized: "Fireplace")
        case .quietLibrary: return String(localized: "Quiet Library")
        case .brownNoise: return String(localized: "Brown Noise")
        }
    }

    var subtitle: String {
        switch self {
        case .off: return String(localized: "Focus in silence")
        case .pianoSatie: return String(localized: "Erik Satie · Gymnopédie No. 3")
        case .pianoClair: return String(localized: "Claude Debussy · Solo Piano")
        case .pianoNocturne: return String(localized: "Erik Satie · Gnossienne No. 1")
        case .pianoReverie: return String(localized: "Claude Debussy · Solo Piano")
        case .pianoChopin18: return String(localized: "Frédéric Chopin · Op. 62 No. 2")
        case .pianoChopin16: return String(localized: "Frédéric Chopin · Op. 55 No. 2")
        case .acousticSatie: return String(localized: "Erik Satie · Classical Guitar")
        case .lightRain: return String(localized: "Soft steady rainfall")
        case .rainWindow: return String(localized: "Cozy rain against the window")
        case .oceanWaves: return String(localized: "Slow coastal swells")
        case .windTrees: return String(localized: "Breeze through pines")
        case .riverStream: return String(localized: "Gentle flowing water")
        case .campfire: return String(localized: "Warm crackling hearth")
        case .quietLibrary: return String(localized: "Soft study room ambience")
        case .brownNoise: return String(localized: "Warm, low-frequency hum")
        }
    }

    var symbolName: String {
        switch self {
        case .off: return "speaker.slash"
        case .pianoSatie, .pianoClair, .pianoNocturne, .pianoReverie,
             .pianoChopin18, .pianoChopin16: return "pianokeys"
        case .acousticSatie: return "guitars"
        case .lightRain: return "cloud.drizzle"
        case .rainWindow: return "cloud.rain"
        case .oceanWaves: return "water.waves"
        case .windTrees: return "wind"
        case .riverStream: return "drop"
        case .campfire: return "flame"
        case .quietLibrary: return "books.vertical"
        case .brownNoise: return "waveform"
        }
    }

    var resourceName: String? {
        switch self {
        case .off: return nil
        case .pianoSatie: return "sound-pianoSatie"
        case .pianoClair: return "sound-pianoClair"
        case .pianoNocturne: return "sound-pianoNocturne"
        case .pianoReverie: return "sound-pianoReverie"
        case .pianoChopin18: return "sound-pianoChopin18"
        case .pianoChopin16: return "sound-pianoChopin16"
        case .acousticSatie: return "sound-acousticSatie"
        case .lightRain: return "sound-lightRain"
        case .rainWindow: return "sound-rainWindow"
        case .oceanWaves: return "sound-oceanWaves"
        case .windTrees: return "sound-windTrees"
        case .riverStream: return "sound-riverStream"
        case .campfire: return "sound-campfire"
        case .quietLibrary: return "sound-quietLibrary"
        case .brownNoise: return "sound-brownNoise"
        }
    }

    var defaultVolume: Float {
        switch self {
        case .off: return 0
        case .brownNoise: return 0.42
        case .pianoSatie, .pianoClair, .pianoNocturne, .pianoReverie,
             .pianoChopin18, .pianoChopin16, .acousticSatie: return 0.58
        case .campfire: return 0.65
        default: return 0.58
        }
    }

    static func tracks(in category: FocusSoundscapeCategory) -> [Self] {
        allCases.filter { $0.category == category }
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
            return String(localized: "Solem offers a \(longBreakMinutes)-minute break after each focus session.")
        }
        return String(localized: "Breaks last \(shortBreakMinutes) min. Every \(sessionsBeforeLongBreak) sessions, your break lasts \(longBreakMinutes) min.")
    }

    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var sessionsBeforeLongBreak = 4
    var soundAndHaptics = true
    var soundscape = FocusSoundscape.off
    var theme = SolemTheme.nocturneGrain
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
        soundscape = try values.decodeIfPresent(FocusSoundscape.self, forKey: .soundscape)
            ?? Self.defaults.soundscape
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
