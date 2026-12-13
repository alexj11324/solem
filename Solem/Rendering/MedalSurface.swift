import MetalKit
import simd
import SwiftUI

struct MedalSurface: UIViewRepresentable {
    let front: UIImage
    let back: UIImage
    let relief: UIImage?
    let yaw: Double
    let pitch: Double

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        guard let resources = MedalMetalResources.shared else {
            let imageView = UIImageView(image: front)
            imageView.contentMode = .scaleAspectFit
            imageView.isUserInteractionEnabled = false
            return imageView
        }

        let view = MTKView(frame: .zero, device: resources.device)
        view.isOpaque = false
        view.isUserInteractionEnabled = false
        view.clearColor = MTLClearColorMake(0, 0, 0, 0)
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        view.sampleCount = resources.sampleCount
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        (view.layer as? CAMetalLayer)?.developerHUDProperties = ["mode": "disabled"]

        let renderer = MedalMetalRenderer(resources: resources)
        context.coordinator.renderer = renderer
        view.delegate = renderer
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        if let imageView = view as? UIImageView {
            let facing = cos(yaw * .pi / 180) * cos(pitch * .pi / 180)
            imageView.image = facing >= 0 ? front : back
            return
        }
        guard let renderer = context.coordinator.renderer else { return }
        let artworkChanged = renderer.setArtwork(front: front, back: back, relief: relief)
        if artworkChanged || renderer.yaw != yaw || renderer.pitch != pitch {
            renderer.yaw = yaw
            renderer.pitch = pitch
            view.setNeedsDisplay()
        }
    }

    final class Coordinator {
        fileprivate var renderer: MedalMetalRenderer?
    }
}

@MainActor
private final class MedalMetalResources {
    static let shared = MedalMetalResources()

    let device: MTLDevice
    let queue: MTLCommandQueue
    let pipeline: MTLRenderPipelineState
    let depthState: MTLDepthStencilState
    let sampleCount: Int
    let faceIndices: MTLBuffer
    let faceIndexCount: Int

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertex = library.makeFunction(name: "solemMedalVertex"),
              let fragment = library.makeFunction(name: "solemMedalFragment") else { return nil }

        let sampleCount = device.supportsTextureSampleCount(4) ? 4 : 1
        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = vertex
        pipelineDescriptor.fragmentFunction = fragment
        pipelineDescriptor.rasterSampleCount = sampleCount
        pipelineDescriptor.depthAttachmentPixelFormat = .depth32Float

        let attachment = pipelineDescriptor.colorAttachments[0]!
        attachment.pixelFormat = .bgra8Unorm
        attachment.isBlendingEnabled = true
        attachment.sourceRGBBlendFactor = .one
        attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
        attachment.sourceAlphaBlendFactor = .one
        attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha

        let depthDescriptor = MTLDepthStencilDescriptor()
        depthDescriptor.depthCompareFunction = .less
        depthDescriptor.isDepthWriteEnabled = true
        // Keep in sync with the vertex shader's grid width.
        let width = 193
        var indices: [UInt16] = []
        indices.reserveCapacity((width - 1) * (width - 1) * 6)
        for row in 0..<(width - 1) {
            for column in 0..<(width - 1) {
                let a = UInt16(row * width + column)
                let b = a + UInt16(width)
                indices.append(contentsOf: [a, a + 1, b, b, a + 1, b + 1])
            }
        }
        let faceIndices = indices.withUnsafeBufferPointer { buffer in
            device.makeBuffer(bytes: buffer.baseAddress!, length: buffer.count * MemoryLayout<UInt16>.stride)
        }
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: pipelineDescriptor),
              let depthState = device.makeDepthStencilState(descriptor: depthDescriptor),
              let faceIndices else { return nil }

        self.device = device
        self.queue = queue
        self.pipeline = pipeline
        self.depthState = depthState
        self.sampleCount = sampleCount
        self.faceIndices = faceIndices
        faceIndexCount = indices.count
    }
}

private final class MedalMetalRenderer: NSObject, MTKViewDelegate {
    var yaw = 0.0
    var pitch = 0.0

    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let depthState: MTLDepthStencilState
    private let faceIndices: MTLBuffer
    private let faceIndexCount: Int
    private var frontImage: UIImage?
    private var backImage: UIImage?
    private var reliefImage: UIImage?
    private var artwork: MedalMetalArtwork?

    @MainActor init(resources: MedalMetalResources) {
        device = resources.device
        queue = resources.queue
        pipeline = resources.pipeline
        depthState = resources.depthState
        faceIndices = resources.faceIndices
        faceIndexCount = resources.faceIndexCount
    }

    @MainActor func setArtwork(front: UIImage, back: UIImage, relief: UIImage?) -> Bool {
        guard frontImage !== front || backImage !== back || reliefImage !== relief else { return false }
        frontImage = front
        backImage = back
        reliefImage = relief
        artwork = MedalMetalArtwork(front: front, back: back, relief: relief, device: device, queue: queue)
        return true
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        view.setNeedsDisplay()
    }

    func draw(in view: MTKView) {
        let size = view.drawableSize
        guard let artwork, size.width > 0, size.height > 0,
              let pass = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable,
              let commands = queue.makeCommandBuffer(),
              let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }

        let yawAngle = Float(yaw.truncatingRemainder(dividingBy: 360) * .pi / 180)
        let pitchAngle = Float(pitch.truncatingRemainder(dividingBy: 360) * .pi / 180)
        let side = min(size.width, size.height)
        var uniforms = MedalUniforms(
            rotation: SIMD4(sin(yawAngle), cos(yawAngle), sin(pitchAngle), cos(pitchAngle)),
            viewport: SIMD4(Float(side / size.width), Float(side / size.height), MedalMetalArtwork.halfDepth, 0),
            tint: SIMD4(artwork.tint.x, artwork.tint.y, artwork.tint.z, artwork.relief == nil ? 0 : 1)
        )

        encoder.setRenderPipelineState(pipeline)
        encoder.setDepthStencilState(depthState)
        encoder.setVertexBuffer(artwork.mesh, offset: 0, index: 0)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<MedalUniforms>.stride, index: 1)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<MedalUniforms>.stride, index: 0)
        encoder.setFragmentTexture(artwork.front, index: 0)
        encoder.setFragmentTexture(artwork.back, index: 1)
        encoder.setVertexTexture(artwork.front, index: 0)
        encoder.setVertexTexture(artwork.back, index: 1)
        encoder.setVertexTexture(artwork.relief ?? artwork.front, index: 2)
        encoder.setFragmentTexture(artwork.relief ?? artwork.front, index: 2)

        // At a head-on angle, draw the unmodified image silhouette, including its antialiasing.
        if abs(uniforms.rotation.y * uniforms.rotation.w) < 0.999999 {
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: artwork.rimVertexCount)
        }
        let facing = uniforms.rotation.y * uniforms.rotation.w
        // At grazing angles the curved edges of both faces can be visible.
        for face: Float in [-1, 1] where face * facing >= -0.32 {
            uniforms.viewport.w = face
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<MedalUniforms>.stride, index: 1)
            encoder.drawIndexedPrimitives(type: .triangle, indexCount: faceIndexCount, indexType: .uint16,
                                          indexBuffer: faceIndices, indexBufferOffset: 0)
        }
        encoder.endEncoding()
        commands.present(drawable)
        commands.commit()
    }
}

private struct MedalUniforms {
    var rotation: SIMD4<Float>
    var viewport: SIMD4<Float>
    var tint: SIMD4<Float>
}

private struct MedalVertex {
    let positionAndFace: SIMD4<Float>
    let normal: SIMD4<Float>

    init(_ position: SIMD3<Float>, normal: SIMD3<Float>, face: Float = 0) {
        positionAndFace = SIMD4(position.x, position.y, position.z, face)
        self.normal = SIMD4(normal.x, normal.y, normal.z, 0)
    }
}

private struct MedalMetalArtwork {
    static let halfDepth: Float = 0.036
    private static let bevel: Float = 0.014
    private static let contourSamples = 360

    let front: MTLTexture
    let back: MTLTexture
    let relief: MTLTexture?
    let mesh: MTLBuffer
    let tint: SIMD3<Float>
    let rimVertexCount: Int

    @MainActor init?(front: UIImage, back: UIImage, relief: UIImage?, device: MTLDevice, queue: MTLCommandQueue) {
        guard let frontPixels = MedalPixels(front), let backPixels = MedalPixels(back),
              let frontTexture = frontPixels.texture(device: device),
              let backTexture = backPixels.texture(device: device),
              let upload = queue.makeCommandBuffer(), let blit = upload.makeBlitCommandEncoder() else { return nil }

        blit.generateMipmaps(for: frontTexture)
        blit.generateMipmaps(for: backTexture)
        let reliefTexture = relief.flatMap { MedalPixels($0)?.texture(device: device) }
        if let reliefTexture { blit.generateMipmaps(for: reliefTexture) }
        blit.endEncoding()
        upload.commit()

        let directions = (0..<Self.contourSamples).map { index in
            let angle = Float(index) * 2 * .pi / Float(Self.contourSamples)
            return SIMD2(cos(angle), sin(angle))
        }
        let frontContour = directions.map(frontPixels.radius)
        let artBackContour = directions.map(backPixels.radius)
        let backContour = directions.indices.map { index in
            // The rear lettering reads left-to-right once the medal is turned over.
            let mirrored = (Self.contourSamples + Self.contourSamples / 2 - index) % Self.contourSamples
            return artBackContour[mirrored]
        }
        let rings = [
            Self.ring(directions, radii: frontContour, inset: Self.bevel, depth: Self.halfDepth),
            Self.ring(directions, radii: frontContour, inset: 0, depth: Self.halfDepth - Self.bevel),
            Self.ring(directions, radii: backContour, inset: 0, depth: -Self.halfDepth + Self.bevel),
            Self.ring(directions, radii: backContour, inset: Self.bevel, depth: -Self.halfDepth)
        ]

        var vertices: [MedalVertex] = []
        for band in 0..<(rings.count - 1) {
            Self.appendRim(from: rings[band], to: rings[band + 1], to: &vertices)
        }
        guard let mesh = vertices.withUnsafeBufferPointer({ vertices in
            guard let base = vertices.baseAddress else { return nil as MTLBuffer? }
            return device.makeBuffer(bytes: base, length: vertices.count * MemoryLayout<MedalVertex>.stride)
        }) else { return nil }

        self.front = frontTexture
        self.back = backTexture
        self.relief = reliefTexture
        self.mesh = mesh
        rimVertexCount = vertices.count
        tint = backPixels.rimColor(directions: directions, radii: artBackContour)
    }

    private static func ring(_ directions: [SIMD2<Float>], radii: [Float], inset: Float, depth: Float) -> [SIMD3<Float>] {
        directions.indices.map { index in
            let previous = (index + contourSamples - 1) % contourSamples
            let next = (index + 1) % contourSamples
            let radius = max(bevel, (radii[previous] + 2 * radii[index] + radii[next]) * 0.25 - inset)
            return SIMD3(directions[index].x * radius, directions[index].y * radius, depth)
        }
    }

    private static func appendRim(from near: [SIMD3<Float>], to far: [SIMD3<Float>], to vertices: inout [MedalVertex]) {
        let normals = near.indices.map { index in
            let previous = (index + contourSamples - 1) % contourSamples
            let next = (index + 1) % contourSamples
            let tangent = (near[next] - near[previous]) + (far[next] - far[previous])
            return simd_normalize(simd_cross(far[index] - near[index], tangent))
        }
        for index in near.indices {
            let next = (index + 1) % contourSamples
            let nearStart = MedalVertex(near[index], normal: normals[index])
            let nearEnd = MedalVertex(near[next], normal: normals[next])
            let farStart = MedalVertex(far[index], normal: normals[index])
            let farEnd = MedalVertex(far[next], normal: normals[next])
            vertices.append(contentsOf: [nearStart, farStart, nearEnd, nearEnd, farStart, farEnd])
        }
    }
}

private struct MedalPixels {
    let width: Int
    let height: Int
    let rgba: [UInt8]

    @MainActor init?(_ image: UIImage) {
        width = Int((image.size.width * image.scale).rounded())
        height = Int((image.size.height * image.scale).rounded())
        guard width > 1, height > 1 else { return nil }

        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: colorSpace, bitmapInfo: bitmapInfo),
              let data = context.data else { return nil }

        // Match UIKit's top-left origin so the first texture row is the top of the artwork.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(context)
        image.draw(in: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
        UIGraphicsPopContext()
        rgba = Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: width * height * 4))
    }

    func texture(device: MTLDevice) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: width,
                                                                   height: height, mipmapped: true)
        descriptor.storageMode = .shared
        descriptor.usage = .shaderRead
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        rgba.withUnsafeBufferPointer { bytes in
            guard let base = bytes.baseAddress else { return }
            texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0,
                            withBytes: base, bytesPerRow: width * 4)
        }
        return texture
    }

    func radius(in direction: SIMD2<Float>) -> Float {
        var radius = 1 / max(abs(direction.x), abs(direction.y))
        let step = 2 / Float(max(width, height))
        while radius > 0 {
            if rgba[pixel(at: direction * radius) + 3] >= 128 { return radius }
            radius -= step
        }
        return step
    }

    func rimColor(directions: [SIMD2<Float>], radii: [Float]) -> SIMD3<Float> {
        var rgb = SIMD3<Float>.zero
        var weight: Float = 0
        for index in stride(from: 0, to: directions.count, by: 6) {
            let offset = pixel(at: directions[index] * radii[index] * 0.96)
            rgb += SIMD3(Float(rgba[offset]), Float(rgba[offset + 1]), Float(rgba[offset + 2]))
            weight += Float(rgba[offset + 3])
        }
        return weight > 0 ? rgb / weight : SIMD3(0.65, 0.61, 0.55)
    }

    private func pixel(at point: SIMD2<Float>) -> Int {
        let x = min(width - 1, max(0, Int((point.x + 1) * 0.5 * Float(width))))
        let y = min(height - 1, max(0, Int((1 - point.y) * 0.5 * Float(height))))
        return (y * width + x) * 4
    }
}
