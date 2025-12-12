import Foundation
import Metal
import MetalKit
import Accelerate
import UIKit
import Photos

final class BlurDetectionService {

    static let shared = BlurDetectionService()

    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let pipeline: MTLComputePipelineState
    private let textureLoader: MTKTextureLoader

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue()
        else { return nil }

        self.device = device
        self.commandQueue = queue
        self.textureLoader = MTKTextureLoader(device: device)

        // Match the kernel name from the .metal file
        let library = try! device.makeDefaultLibrary(bundle: .main)
        let function = library.makeFunction(name: "laplacianGrayscale")!
        self.pipeline = try! device.makeComputePipelineState(function: function)
    }

    /// Returns variance of Laplacian; lower = blurrier
    func blurScore(for image: UIImage) -> Float {
        guard let cgImage = image.cgImage else { return 0 }

        // Make it small; we only care about structure, not detail
        let targetSize = CGSize(width: 96, height: 96)
        guard let scaledCG = cgImage.scaled(to: targetSize) else { return 0 }

        // 1. Create input texture
        let inTexture: MTLTexture
        do {
            inTexture = try textureLoader.newTexture(
                cgImage: scaledCG,
                options: [
                    MTKTextureLoader.Option.SRGB : false
                ]
            )
        } catch {
            return 0
        }

        // 2. Create output texture (single-channel float)
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .r32Float,
            width: inTexture.width,
            height: inTexture.height,
            mipmapped: false
        )
        desc.usage = [.shaderWrite, .shaderRead]
        guard let outTexture = device.makeTexture(descriptor: desc) else { return 0 }

        // 3. Encode compute pass
        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder()
        else { return 0 }

        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(inTexture, index: 0)
        encoder.setTexture(outTexture, index: 1)

        let w = pipeline.threadExecutionWidth
        let h = max(1, pipeline.maxTotalThreadsPerThreadgroup / w)
        let threadsPerThreadgroup = MTLSize(width: w, height: h, depth: 1)

        let threadsPerGrid = MTLSize(
            width: inTexture.width,
            height: inTexture.height,
            depth: 1
        )

        encoder.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        // 4. Read back data & compute variance
        let width = outTexture.width
        let height = outTexture.height
        let count = width * height

        var values = [Float](repeating: 0, count: count)

        values.withUnsafeMutableBytes { ptr in
            let rowBytes = width * MemoryLayout<Float>.size
            outTexture.getBytes(
                ptr.baseAddress!,
                bytesPerRow: rowBytes,
                from: MTLRegion(
                    origin: MTLOrigin(x: 0, y: 0, z: 0),
                    size: MTLSize(width: width, height: height, depth: 1)
                ),
                mipmapLevel: 0
            )
        }

        var mean: Float = 0
        var variance: Float = 0

        vDSP_normalize(
            values,
            1,
            nil,
            1,
            &mean,
            &variance,
            vDSP_Length(count)
        )

        return variance
    }
    
    static func loadSmallThumbnail(asset: PHAsset) async -> UIImage? {
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .highQualityFormat
        opts.resizeMode = .fast
        opts.isSynchronous = false
        opts.isNetworkAccessAllowed = false   // 🚀 critical!
        
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 96, height: 96), // fast & reliable
                contentMode: .aspectFill,
                options: opts
            ) { img, _ in
                continuation.resume(returning: img)
            }
        }
    }

}

