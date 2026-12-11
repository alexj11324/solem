import MetalKit
import SwiftUI

struct MetalThemeBackground: UIViewRepresentable {
    let theme: SolemTheme
    let reduceMotion: Bool
    let isAnimating: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        guard let device = MTLCreateSystemDefaultDevice(),
              let renderer = MetalThemeRenderer(device: device) else {
            let fallback = UIView()
            fallback.backgroundColor = theme.fallbackUIColor
            return fallback
        }

        let view = MTKView(frame: .zero, device: device)
        view.delegate = renderer
        renderer.theme = theme
        renderer.reduceMotion = reduceMotion
        context.coordinator.renderer = renderer
        configure(view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        guard let metalView = uiView as? MTKView else {
            uiView.backgroundColor = theme.fallbackUIColor
            return
        }
        context.coordinator.renderer?.theme = theme
        context.coordinator.renderer?.reduceMotion = reduceMotion
        configure(metalView)
        if metalView.isPaused {
            metalView.setNeedsDisplay()
        }
    }

    private func configure(_ view: MTKView) {
        view.isOpaque = true
        view.enableSetNeedsDisplay = true
        view.preferredFramesPerSecond = reduceMotion ? 1 : 24
        view.isPaused = reduceMotion || !isAnimating
        view.contentMode = .scaleAspectFill
    }

    final class Coordinator {
        var renderer: MetalThemeRenderer?
    }
}

final class MetalThemeRenderer: NSObject, MTKViewDelegate {
    var theme: SolemTheme = .flutedGlass
    var reduceMotion = false

    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private var pipelines: [SolemTheme: MTLRenderPipelineState] = [:]
    private let startTime = CACurrentMediaTime()

    init?(device: MTLDevice) {
        self.device = device
        guard let commandQueue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertexFunction = library.makeFunction(name: "solemVertex") else {
            return nil
        }
        self.commandQueue = commandQueue

        super.init()

        for theme in SolemTheme.allCases {
            guard let fragmentFunction = library.makeFunction(name: theme.shaderFunctionName) else {
                return nil
            }
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = vertexFunction
            descriptor.fragmentFunction = fragmentFunction
            descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
            do {
                pipelines[theme] = try device.makeRenderPipelineState(descriptor: descriptor)
            } catch {
                return nil
            }
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        view.setNeedsDisplay()
    }

    func draw(in view: MTKView) {
        guard let pipeline = pipelines[theme],
              let renderPassDescriptor = view.currentRenderPassDescriptor,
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
