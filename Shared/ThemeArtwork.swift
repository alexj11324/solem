import SwiftUI

extension SolemTheme {
    // Pair each pre-rendered orb with a lighter accent for text against the dark background.
    var artwork: (image: ImageResource, accent: UInt32) {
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
