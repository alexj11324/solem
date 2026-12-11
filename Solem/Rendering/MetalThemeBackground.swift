import MetalKit
import SwiftUI

struct ThemePreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false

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
    let theme: SolemTheme
    let reduceMotion: Bool
    let isAnimating: Bool
    var isPreview = false

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        guard let resources = ThemeResources.shared,
              let pipeline = resources.pipeline(for: theme) else {
            let fallback = UIView()
            fallback.backgroundColor = theme.fallbackUIColor
            return fallback
        }

        let view = MTKView(frame: .zero, device: resources.device)
        let renderer = MetalThemeRenderer(commandQueue: resources.commandQueue, pipeline: pipeline)
        view.delegate = renderer
        renderer.reduceMotion = reduceMotion
        context.coordinator.renderer = renderer
        view.isOpaque = true
        view.isUserInteractionEnabled = false
        view.preferredFramesPerSecond = isPreview ? 12 : 24
        if isPreview {
            view.contentScaleFactor = 1.5
        }
        configure(view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        guard let metalView = uiView as? MTKView else {
            uiView.backgroundColor = theme.fallbackUIColor
            return
        }
        guard let renderer = context.coordinator.renderer,
              let pipeline = ThemeResources.shared?.pipeline(for: theme) else { return }
        let needsRedraw = renderer.pipeline !== pipeline || renderer.reduceMotion != reduceMotion
        renderer.pipeline = pipeline
        renderer.reduceMotion = reduceMotion
        configure(metalView)
        if needsRedraw && metalView.isPaused {
            metalView.setNeedsDisplay()
        }
    }

    private func configure(_ view: MTKView) {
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
    private let library: MTLLibrary
    private let vertexFunction: MTLFunction
    private var pipelines: [SolemTheme: MTLRenderPipelineState] = [:]

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertexFunction = library.makeFunction(name: "solemVertex") else {
            return nil
        }
        self.device = device
        self.commandQueue = commandQueue
        self.library = library
        self.vertexFunction = vertexFunction
    }

    func pipeline(for theme: SolemTheme) -> MTLRenderPipelineState? {
        if let pipeline = pipelines[theme] { return pipeline }
        guard let fragment = library.makeFunction(name: theme.shaderFunctionName) else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor)
        pipelines[theme] = pipeline
        return pipeline
    }
}

final class MetalThemeRenderer: NSObject, MTKViewDelegate {
    var pipeline: MTLRenderPipelineState
    var reduceMotion = false

    private let commandQueue: MTLCommandQueue
    private let startTime = CACurrentMediaTime()

    init(commandQueue: MTLCommandQueue, pipeline: MTLRenderPipelineState) {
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

        var time = reduceMotion ? Float(0) : Float(CACurrentMediaTime() - startTime)
        var resolution = SIMD2<Float>(Float(view.drawableSize.width), Float(view.drawableSize.height))

        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&time, length: MemoryLayout<Float>.stride, index: 0)
        encoder.setFragmentBytes(&resolution, length: MemoryLayout<SIMD2<Float>>.stride, index: 1)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
