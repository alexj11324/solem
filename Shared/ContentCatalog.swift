import CryptoKit
import Foundation
import ImageIO
import os

enum SolemThemeEngine: String, CaseIterable {
    case nocturneGrain
    case curlInk
    case tidalDots
    case eclipseMist
    case architecturalGlass
    case celadonArc
    case brushedTitanium
    case tideOcean
    case rainWindow
    case silentSnow
    case mountainMist
    case obsidian
    case alabaster
    case sageMist
    case midnightSlate
    case warmEspresso
    case windowLight
    case solarHorizon
    case silkRibbon
    case zenRipple
    case breatheHalo
    case warmPrism
    case simplexNoise
    case dusk
    case auroraSilk
    case bokehDrift
    case solarCaustics
    case moltenGlass
    case velvetContour
    case prismMist
    case nebulaDrift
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

    var isPhotoFilter: Bool {
        switch self {
        case .paperTexture, .flutedGlass, .water, .imageDithering, .halftoneDots, .halftoneCmyk,
             .lensDistortion: true
        default: false
        }
    }

    var acceptsTexture: Bool {
        isPhotoFilter || self == .heatmap || self == .liquidMetal || self == .gemSmoke
    }

    // Curated 100% pure Metal focus collection: Solem's signature sculptural themes first,
    // followed by our strongest calm optical & atmospheric Metal shaders.
    var isFocusCurated: Bool {
        switch self {
        case .tidalDots, .eclipseMist, .nocturneGrain, .architecturalGlass, .brushedTitanium,
             .dusk, .amberSun, .solarHorizon, .silkRibbon, .zenRipple,
             .breatheHalo, .warmPrism, .auroraSilk, .curlInk:
            return true
        default:
            return false
        }
    }

    // Soft atmospheric/fluid shaders look identical at 1.5x and cut iPhone GPU fill cost ~44%.
    // Crisp dot matrices, brushed metal striations, and frosted seams stay at 2.0x.
    var prefersSoftScale: Bool {
        switch self {
        case .eclipseMist, .nocturneGrain, .celadonArc,
             .obsidian, .alabaster, .sageMist, .midnightSlate, .warmEspresso,
             .windowLight, .solarHorizon, .silkRibbon, .breatheHalo, .warmPrism,
             .auroraSilk, .prismMist, .meshGradient, .warp, .simplexNoise,
             .moltenGlass, .nebulaDrift, .dusk, .staticRadialGradient, .smokeRing:
            return true
        default:
            return false
        }
    }
}

private enum CatalogAccess: String, Decodable, Sendable {
    case free
    case pro
}

enum CatalogFeature: String, CaseIterable, Sendable {
    case autoStart
    case advancedStats
    case focusStats
    case intervals
    case projectInsights
    case cloudSync
    case appleHealth
    case systemAlarm
}

struct CatalogTheme: Decodable, Sendable {
    let id, engine, title, orb: String
    let accent: UInt32
    let speed: Double
    let texture: String?
    let dark: Bool?
    private let access: CatalogAccess?

    var isProOnly: Bool {
        access.map { $0 == .pro } ?? Self.defaultRequiresPro(id)
    }

    static func defaultRequiresPro(_ id: String) -> Bool {
        switch id {
        case "nocturneGrain", "curlInk":
            false
        default:
            true
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, engine, title, orb, accent, speed, texture, dark, access
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        engine = try values.decode(String.self, forKey: .engine)
        title = try values.decode(String.self, forKey: .title)
        orb = try values.decode(String.self, forKey: .orb)
        accent = try values.decode(UInt32.self, forKey: .accent)
        speed = try values.decode(Double.self, forKey: .speed)
        texture = try values.decodeIfPresent(String.self, forKey: .texture)
        dark = try values.decodeIfPresent(Bool.self, forKey: .dark)
        access = values.contains(.access) ? try values.decode(CatalogAccess.self, forKey: .access) : nil
    }
}

struct CatalogBadge: Decodable, Sendable {
    let id, rule, title, caption, art: String
    let target: Int
    let outline, lockedText, earnedText: String?
    let inset: Double?
}

struct CatalogAsset: Decodable, Sendable {
    let sha256: String
    let `extension`: String
    let bytes: Int

    var filename: String { "\(sha256).\(`extension`)" }
}

struct CatalogReviewPrompt: Decodable, Equatable, Sendable {
    let enabled: Bool
    let minCompletedSessions: Int
    let minDaysSinceInstall: Int
    let cooldownDays: Int
    let oncePerAppVersion: Bool

    static let defaults = CatalogReviewPrompt(
        enabled: true,
        minCompletedSessions: 3,
        minDaysSinceInstall: 0,
        cooldownDays: 90,
        oncePerAppVersion: true
    )
}

struct CatalogPromoOffer: Decodable, Equatable, Sendable {
    enum UseMetric: String, Decodable, Equatable, Sendable {
        case completedSessions
        case appOpens
        case either
    }

    enum TriggerMoment: String, Decodable, Equatable, Hashable, Sendable {
        case afterSession
        case onForeground
    }

    let enabled: Bool
    let campaignID: String
    let offeringID: String
    let useMetric: UseMetric
    let minUses: Int
    let maxUses: Int?
    let probability: Double
    let cooldownHours: Int
    let maxDisplays: Int
    let triggerMoments: [TriggerMoment]
    let badgeText: String?
    let headline: String?
    let subheadline: String?
}

// Both the app and widget read a single published snapshot. Only the main app writes it.
struct ContentCatalog: Decodable, Sendable {
    let schema: Int
    let revision: String
    let themes: [CatalogTheme]
    let badges: [CatalogBadge]
    let assets: [String: CatalogAsset]
    private let features: [String: CatalogAccess]
    let reviewPrompt: CatalogReviewPrompt?
    let promoOffer: CatalogPromoOffer?

    private enum CodingKeys: String, CodingKey {
        case schema, revision, themes, badges, assets, features, reviewPrompt, promoOffer
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        schema = try values.decode(Int.self, forKey: .schema)
        revision = try values.decode(String.self, forKey: .revision)
        themes = try values.decode([CatalogTheme].self, forKey: .themes)
        badges = try values.decode([CatalogBadge].self, forKey: .badges)
        assets = try values.decode([String: CatalogAsset].self, forKey: .assets)
        features = values.contains(.features) ? try values.decode([String: CatalogAccess].self, forKey: .features) : [:]
        reviewPrompt = try values.decodeIfPresent(CatalogReviewPrompt.self, forKey: .reviewPrompt)
        promoOffer = try values.decodeIfPresent(CatalogPromoOffer.self, forKey: .promoOffer)
    }

    static func effectiveReviewPrompt(in catalog: Self?) -> CatalogReviewPrompt {
        catalog?.reviewPrompt ?? .defaults
    }

    static func requiresPro(_ feature: CatalogFeature, in catalog: Self?) -> Bool {
        if let access = catalog?.features[feature.rawValue] { return access == .pro }
        // First launch and catalogs from before a feature shipped use the same defaults.
        switch feature {
        case .autoStart: return false
        case .advancedStats, .focusStats, .intervals, .projectInsights, .cloudSync, .appleHealth, .systemAlarm: return true
        }
    }

    static let directory: URL = {
        let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.alexj11324.solem")
        let support = group?.appending(path: "Library/Application Support") ?? URL.applicationSupportDirectory
        return support.appending(path: "SolemContent/v1", directoryHint: .isDirectory)
    }()
    static var manifestURL: URL { directory.appending(path: "catalog.json") }

    private static let snapshot = OSAllocatedUnfairLock(initialState: readCache())
    static var current: Self? { snapshot.withLock { $0 } }

    static func activate(_ catalog: Self) {
        snapshot.withLock { $0 = catalog }
    }

    static func readCache() -> Self? {
        guard let data = try? Data(contentsOf: manifestURL), let catalog = try? parse(data),
              catalog.assets.values.allSatisfy({ catalog.hasFile($0) }) else { return nil }
        return catalog
    }

    func assetURL(_ key: String) -> URL? {
        assets[key].map { Self.directory.appending(path: $0.filename) }
    }

    func hasFile(_ asset: CatalogAsset) -> Bool {
        let url = Self.directory.appending(path: asset.filename)
        return (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) == asset.bytes
    }

    enum Invalid: Error {
        case catalog, theme, badge, asset, reviewPrompt, promoOffer
    }

    static func parse(_ data: Data, previous: Self? = nil) throws -> Self {
        guard data.count <= 512 * 1024 else { throw Invalid.catalog }
        let catalog = try JSONDecoder().decode(Self.self, from: data)
        let themes = catalog.themes
        let badges = catalog.badges
        let assets = catalog.assets
        guard catalog.schema == 1, isDigest(catalog.revision),
              (1...128).contains(themes.count), (1...256).contains(badges.count),
              catalog.features.keys.allSatisfy(isKey),
              Set(themes.map(\.id)).count == themes.count,
              Set(badges.map(\.id)).count == badges.count else { throw Invalid.catalog }
        guard let fallback = themes.first(where: { $0.id == SolemThemeEngine.simplexNoise.rawValue }),
              fallback.engine == SolemThemeEngine.simplexNoise.rawValue, !fallback.isProOnly else { throw Invalid.theme }

        var referenced = Set<String>()
        for theme in themes {
            guard isKey(theme.id), theme.id != "dithering", validText(theme.title),
                  let engine = SolemThemeEngine(rawValue: theme.engine),
                  theme.texture == nil || engine.acceptsTexture,
                  theme.accent <= 0xffffff, (0.1...4).contains(theme.speed) else { throw Invalid.theme }
            referenced.insert(theme.orb)
            if let texture = theme.texture { referenced.insert(texture) }
        }

        for badge in badges {
            guard isKey(badge.id), validText(badge.title), validText(badge.caption),
                  ["sessions", "hours", "streak", "date"].contains(badge.rule),
                  (1...1_000_000).contains(badge.target),
                  badge.inset.map({ $0 > 0 && $0 <= 1 }) ?? true,
                  badge.rule != "date" || (validText(badge.lockedText) && validText(badge.earnedText))
            else { throw Invalid.badge }
            referenced.insert(badge.art)
            if let outline = badge.outline { referenced.insert(outline) }
        }

        // Replaying a user's history must not revoke a badge or move its earning date.
        let byID = Dictionary(uniqueKeysWithValues: badges.map { ($0.id, $0) })
        for (rule, goals) in ["sessions": [1, 10, 50, 100], "hours": [1, 5, 25, 100], "streak": [3, 7, 14, 30]] {
            for goal in goals {
                guard let badge = byID["\(rule)-\(goal)"], badge.rule == rule, badge.target == goal,
                      rule != "sessions" || badge.inset != nil else { throw Invalid.badge }
            }
        }
        guard byID["christmas-2026"]?.rule == "date", byID["christmas-2026"]?.target == 20812 else {
            throw Invalid.badge
        }
        for old in previous?.badges ?? [] {
            guard let new = byID[old.id], new.rule == old.rule, new.target == old.target else { throw Invalid.badge }
        }

        guard referenced == Set(assets.keys), assets.allSatisfy({ key, asset in
            isKey(key) && isDigest(asset.sha256) && ["png", "jpg", "webp"].contains(asset.extension)
                && (1...4 * 1024 * 1024).contains(asset.bytes)
        }), assets.values.reduce(0, { $0 + $1.bytes }) <= 40 * 1024 * 1024 else { throw Invalid.asset }

        if let review = catalog.reviewPrompt {
            guard (1...1000).contains(review.minCompletedSessions),
                  (0...365).contains(review.minDaysSinceInstall),
                  (1...3650).contains(review.cooldownDays) else {
                throw Invalid.reviewPrompt
            }
        }

        if let promo = catalog.promoOffer {
            guard isKey(promo.campaignID),
                  isKey(promo.offeringID),
                  (1...1000).contains(promo.minUses),
                  promo.maxUses.map({ $0 >= promo.minUses && $0 <= 10_000 }) ?? true,
                  promo.probability.isFinite, (0.0...1.0).contains(promo.probability),
                  (0...8760).contains(promo.cooldownHours),
                  (1...20).contains(promo.maxDisplays),
                  !promo.triggerMoments.isEmpty,
                  Set(promo.triggerMoments).count == promo.triggerMoments.count,
                  promo.badgeText.map({ validText($0, maxLength: 40) }) ?? true,
                  promo.headline.map({ validText($0, maxLength: 120) }) ?? true,
                  promo.subheadline.map({ validText($0, maxLength: 240) }) ?? true else {
                throw Invalid.promoOffer
            }
        }

        return catalog
    }

    static func verify(_ data: Data, asset: CatalogAsset) throws {
        guard data.count == asset.bytes,
              SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == asset.sha256,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) == 1, CGImageSourceGetStatus(source) == .statusComplete,
              let type = CGImageSourceGetType(source) as String?,
              type == ["png": "public.png", "jpg": "public.jpeg", "webp": "org.webmproject.webp"][asset.extension],
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              (1...4096).contains(width), (1...4096).contains(height),
              CGImageSourceCreateImageAtIndex(source, 0, nil) != nil else { throw Invalid.asset }
    }

    private static func validText(_ text: String?, maxLength: Int = 500) -> Bool {
        guard let text else { return false }
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && text.count <= maxLength
    }

    private static func isKey(_ value: String) -> Bool {
        !value.isEmpty && value.utf8.count <= 96 && value.utf8.allSatisfy {
            (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 95
        }
    }

    private static func isDigest(_ value: String) -> Bool {
        value.utf8.count == 64 && value.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }
}
