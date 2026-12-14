import MetalKit
import SwiftUI

struct ThemePreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false
    // Include the catalog in SwiftUI's inputs even when the selected ID stays the same.
    private let catalogRevision = ContentCatalog.current?.revision

    let theme: SolemTheme
    var isCovered = false

    var body: some View {
        let preview = MetalThemeBackground(
            theme: theme,
            reduceMotion: reduceMotion,
            isAnimating: isVisible && scenePhase == .active && !isCovered,
            isPreview: true
        )
        if #available(iOS 18, *) {
            preview.onScrollVisibilityChange(threshold: 0.1) { isVisible = $0 }
        } else {
            preview.onAppear { isVisible = true }
                .onDisappear { isVisible = false }
        }
    }
}

struct MetalThemeBackground: UIViewRepresentable {
    private let catalogRevision = ContentCatalog.current?.revision
    let theme: SolemTheme
    let reduceMotion: Bool
    let isAnimating: Bool
    var isPreview = false

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let catalog = ContentCatalog.current
        let engine = theme.engine(in: catalog)
        guard let resources = ThemeResources.shared,
              let pipeline = resources.pipeline(for: engine) else {
            let fallback = UIView()
            fallback.backgroundColor = theme.fallbackUIColor
            return fallback
        }

        let view = MTKView(frame: .zero, device: resources.device)
        // A decorative background must not put the system performance overlay over timer controls.
        (view.layer as? CAMetalLayer)?.developerHUDProperties = ["mode": "disabled"]
        let renderer = MetalThemeRenderer(
            commandQueue: resources.commandQueue,
            pipeline: pipeline,
            noiseTexture: resources.noiseTexture
        )
        let entry = theme.catalogEntry(in: catalog)
        renderer.imageTexture = resources.image(for: engine, key: entry?.texture, in: catalog)
        renderer.animationSpeed = entry?.speed ?? 1
        view.delegate = renderer
        renderer.reduceMotion = reduceMotion
        context.coordinator.renderer = renderer
        view.isOpaque = true
        view.isUserInteractionEnabled = false
        view.preferredFramesPerSecond = isPreview ? 24 : 60
        configure(view, engine: engine)
        if view.isPaused {
            view.setNeedsDisplay()
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        guard let metalView = uiView as? MTKView else {
            uiView.backgroundColor = theme.fallbackUIColor
            return
        }
        let catalog = ContentCatalog.current
        let engine = theme.engine(in: catalog)
        guard let renderer = context.coordinator.renderer, let resources = ThemeResources.shared,
              let pipeline = resources.pipeline(for: engine) else { return }
        let entry = theme.catalogEntry(in: catalog)
        let texture = resources.image(for: engine, key: entry?.texture, in: catalog)
        let speed = entry?.speed ?? 1
        let pipelineChanged = renderer.pipeline !== pipeline
        let needsRedraw = pipelineChanged || renderer.imageTexture !== texture ||
            renderer.animationSpeed != speed || renderer.reduceMotion != reduceMotion
        renderer.pipeline = pipeline
        renderer.imageTexture = texture
        renderer.animationSpeed = speed
        renderer.reduceMotion = reduceMotion
        if pipelineChanged {
            renderer.reseedPhase()
        }
        configure(metalView, engine: engine)
        if needsRedraw && metalView.isPaused {
            metalView.setNeedsDisplay()
        }
    }

    private func configure(_ view: MTKView, engine: SolemThemeEngine) {
        // Bound GPU fill cost per Apple TBDR guidelines: 1.5x for soft fluid shaders, 2x for crisp geometry/photos.
        let maxScale: CGFloat = (isPreview || engine.prefersSoftScale) ? 1.5 : 2.0
        let scale = min(view.traitCollection.displayScale, maxScale)
        if view.contentScaleFactor != scale {
            view.contentScaleFactor = scale
        }
        // Adapt frame rate for battery & thermals: 20fps in Low Power Mode, 24fps in previews, 30fps for slow fluids.
        let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        let targetFPS = lowPower ? 20 : (isPreview ? 24 : (engine.prefersSoftScale ? 30 : 60))
        if view.preferredFramesPerSecond != targetFPS {
            view.preferredFramesPerSecond = targetFPS
        }
        let paused = reduceMotion || !isAnimating
        if view.enableSetNeedsDisplay != paused {
            view.enableSetNeedsDisplay = paused
        }
        if view.isPaused != paused {
            view.isPaused = paused
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        guard let view = uiView as? MTKView else { return }
        view.isPaused = true
        view.delegate = nil
    }

    final class Coordinator {
        var renderer: MetalThemeRenderer?
    }
}

// The timer, banner and visible tiles all use the same Metal device and pixel format.
@MainActor
private final class ThemeResources {
    static let shared = ThemeResources()
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    let noiseTexture: MTLTexture
    private let library: MTLLibrary
    private let vertexFunction: MTLFunction
    private var bundledImages: [String: MTLTexture] = [:]
    private var remoteImages: [String: MTLTexture?] = [:]
    private var remoteImageRevision: String?
    private var pipelines: [SolemThemeEngine: MTLRenderPipelineState] = [:]

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue(),
              let url = Bundle.main.url(forResource: "PaperNoise", withExtension: "png"),
              let noiseTexture = try? MTKTextureLoader(device: device).newTexture(
                  URL: url, options: [.SRGB: false]
              ),
              let library = device.makeDefaultLibrary(),
              let vertexFunction = library.makeFunction(name: "solemVertex") else {
            return nil
        }
        self.device = device
        self.commandQueue = commandQueue
        self.library = library
        self.noiseTexture = noiseTexture
        self.vertexFunction = vertexFunction
    }

    // Each photographic filter has a compact first-launch preview. The catalog supplies full-size textures.
    func image(for engine: SolemThemeEngine, key: String?, in catalog: ContentCatalog?) -> MTLTexture? {
        let name: String
        let fileExtension: String
        switch engine {
        case .tideOcean, .rainWindow, .silentSnow, .mountainMist:
            name = "Scene-\(engine.rawValue)"
            fileExtension = "jpg"
        case .paperTexture, .flutedGlass, .water, .imageDithering, .halftoneDots, .halftoneCmyk, .lensDistortion:
            name = "Preview-\(engine.rawValue)"
            fileExtension = "webp"
        case .heatmap:
            name = "PaperHeatmap"
            fileExtension = "png"
        case .liquidMetal:
            name = "PaperLiquidMetal"
            fileExtension = "png"
        case .gemSmoke:
            name = "PaperGemSmoke"
            fileExtension = "png"
        default: return nil
        }
        if let catalog, let key, let texture = remoteImage(for: key, in: catalog) {
            return texture
        }
        if let image = bundledImages[name] { return image }
        guard let url = Bundle.main.url(forResource: name, withExtension: fileExtension) else { return nil }
        let texture = loadImage(at: url)
        bundledImages[name] = texture
        return texture
    }

    private func remoteImage(for key: String, in catalog: ContentCatalog) -> MTLTexture? {
        if remoteImageRevision != catalog.revision {
            remoteImages.removeAll()
            remoteImageRevision = catalog.revision
        }
        if let image = remoteImages[key] { return image }
        let image = catalog.assetURL(key).flatMap(loadImage(at:))
        remoteImages.updateValue(image, forKey: key)
        return image
    }

    private func loadImage(at url: URL) -> MTLTexture? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        return try? MTKTextureLoader(device: device).newTexture(
            cgImage: image, options: [.SRGB: false, .generateMipmaps: true]
        )
    }

    func pipeline(for engine: SolemThemeEngine) -> MTLRenderPipelineState? {
        if let pipeline = pipelines[engine] { return pipeline }
        guard let fragment = library.makeFunction(name: engine.shaderFunctionName) else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor)
        pipelines[engine] = pipeline
        return pipeline
    }
}

final class MetalThemeRenderer: NSObject, MTKViewDelegate {
    var pipeline: MTLRenderPipelineState
    var imageTexture: MTLTexture?
    var reduceMotion = false
    var animationSpeed: Double = 1 {
        didSet {
            guard animationSpeed != oldValue else { return }
            let now = CACurrentMediaTime()
            phase += (now - speedChangedAt) * oldValue
            speedChangedAt = now
        }
    }

    private let commandQueue: MTLCommandQueue
    private let noiseTexture: MTLTexture
    private var speedChangedAt = CACurrentMediaTime()
    private var phase: Double = Double.random(in: 17...719)

    func reseedPhase() {
        phase = Double.random(in: 17...719)
        speedChangedAt = CACurrentMediaTime()
    }

    init(commandQueue: MTLCommandQueue, pipeline: MTLRenderPipelineState, noiseTexture: MTLTexture) {
        self.noiseTexture = noiseTexture
        self.commandQueue = commandQueue
        self.pipeline = pipeline
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        view.setNeedsDisplay()
    }

    func draw(in view: MTKView) {
        guard let renderPassDescriptor = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable,
              view.drawableSize.width > 0,
              view.drawableSize.height > 0,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }

        var time = reduceMotion ? Float(0) : Float(phase + (CACurrentMediaTime() - speedChangedAt) * animationSpeed)
        var resolution = SIMD2<Float>(Float(view.drawableSize.width), Float(view.drawableSize.height))

        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&time, length: MemoryLayout<Float>.stride, index: 0)
        encoder.setFragmentBytes(&resolution, length: MemoryLayout<SIMD2<Float>>.stride, index: 1)
        encoder.setFragmentTexture(noiseTexture, index: 0)
        encoder.setFragmentTexture(imageTexture, index: 1)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
