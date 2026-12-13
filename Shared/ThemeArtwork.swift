import ImageIO
import SwiftUI

extension SolemTheme {
    var artwork: (image: ImageResource, accent: UInt32) {
        let catalog = ContentCatalog.current
        let bundled = engine(in: catalog).bundledArtwork
        return (bundled.image, catalogEntry(in: catalog)?.accent ?? bundled.accent)
    }

    var orbImage: Image {
        let catalog = ContentCatalog.current
        if let catalog, let entry = catalogEntry(in: catalog),
           let image = ThemeOrbImages.image(for: entry.orb, in: catalog) {
            return Image(uiImage: image)
        }
        return Image(engine(in: catalog).bundledArtwork.image)
    }
}

private enum ThemeOrbImages {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()
    private static let missingImage = UIImage()

    static func image(for key: String, in catalog: ContentCatalog) -> UIImage? {
        let cacheKey = "\(catalog.revision)/\(key)" as NSString
        if let image = cache.object(forKey: cacheKey) {
            return image === missingImage ? nil : image
        }
        guard let url = catalog.assetURL(key),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let artwork = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceShouldCacheImmediately: true,
                  kCGImageSourceThumbnailMaxPixelSize: 512
              ] as CFDictionary) else {
            cache.setObject(missingImage, forKey: cacheKey)
            return nil
        }
        let image = UIImage(cgImage: artwork)
        cache.setObject(image, forKey: cacheKey, cost: artwork.bytesPerRow * artwork.height)
        return image
    }
}

private extension SolemThemeEngine {
    // Pair each pre-rendered orb with a lighter accent for text against the dark background.
    var bundledArtwork: (image: ImageResource, accent: UInt32) {
        switch self {
        case .dusk: return (.focusOrb, 0xFFA646)
        case .amberSun: return (.amberSunOrb, 0xFFBC54)
        case .paperTexture: return (.paperTextureOrb, 0xFFC469)
        case .flutedGlass: return (.flutedGlassOrb, 0xFFCD77)
        case .water: return (.waterOrb, 0xAEE5FF)
        case .imageDithering: return (.imageDitheringOrb, 0xC2FF90)
        case .halftoneDots: return (.halftoneDotsOrb, 0xE8E3D5)
        case .halftoneCmyk: return (.halftoneCmykOrb, 0xFFCA57)
        case .lensDistortion: return (.lensDistortionOrb, 0xFFACAC)
        case .heatmap: return (.heatmapOrb, 0xFFA55C)
        case .liquidMetal: return (.liquidMetalOrb, 0xC7D3F9)
        case .gemSmoke: return (.gemSmokeOrb, 0xE9E6E0)
        case .meshGradient: return (.meshGradientOrb, 0xE6B5FF)
        case .staticMeshGradient: return (.staticMeshGradientOrb, 0xFBB1E4)
        case .staticRadialGradient: return (.staticRadialGradientOrb, 0x6AFBFF)
        case .dithering: return (.ditheringOrb, 0x55C8FF)
        case .grainGradient: return (.grainGradientOrb, 0xCE9CFF)
        case .dotOrbit: return (.dotOrbitOrb, 0xFF894D)
        case .dotGrid: return (.dotGridOrb, 0xC7CBD4)
        case .warp: return (.warpOrb, 0xB298FF)
        case .spiral: return (.spiralOrb, 0x70D8FF)
        case .swirl: return (.swirlOrb, 0xFF9CA6)
        case .waves: return (.wavesOrb, 0xFFDE42)
        case .neuroNoise: return (.neuroNoiseOrb, 0x94CDFF)
        case .perlinNoise: return (.perlinNoiseOrb, 0xB59AFF)
        case .simplexNoise: return (.simplexNoiseOrb, 0xFF9C81)
        case .voronoi: return (.voronoiOrb, 0xFFC967)
        case .pulsingBorder: return (.pulsingBorderOrb, 0xC0B6FF)
        case .metaballs: return (.metaballsOrb, 0xFFB040)
        case .colorPanels: return (.colorPanelsOrb, 0xFAA9DC)
        case .smokeRing: return (.smokeRingOrb, 0xEDEDED)
        case .godRays: return (.godRaysOrb, 0xA89AFF)
        }
    }
}
