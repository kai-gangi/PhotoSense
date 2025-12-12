
import Vision
import CoreML
import UIKit

/// Provides scene classification using a CoreML model.
actor SceneEmbeddingService {
    static let shared = SceneEmbeddingService()
    private let classifier: VNCoreMLModel = {
        let config = MLModelConfiguration()
        guard let modelURL = Bundle.main.url(forResource: "Resnet50", withExtension: "mlmodelc") else {
            fatalError("Resnet50.mlmodelc not found in bundle.")
        }
        let compiledModel = try! MLModel(contentsOf: modelURL, configuration: config)
        let vnModel = try! VNCoreMLModel(for: compiledModel)
        return vnModel
    }()
    private init() {}
    /// Classifies the given image and returns top scene labels.
    func classify(_ image: UIImage) async -> [String]? {
        let targetSize = CGSize(width: 224, height: 224)
        guard let resized = image.resized(to: targetSize),
              let rgbImage = resized.normalizedRGB(),
              let cg = rgbImage.cgImage else { return nil }
        let request = VNCoreMLRequest(model: classifier)
        let handler = VNImageRequestHandler(cgImage: cg)
        do {
            try handler.perform([request])
            let obs = request.results as? [VNClassificationObservation] ?? []
            return obs.prefix(3).map { $0.identifier }
        } catch {
            return nil
        }
    }
}

// MARK: - UIImage helpers for resizing and RGB normalization
private extension UIImage {
    func resized(to size: CGSize) -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
        defer { UIGraphicsEndImageContext() }
        self.draw(in: CGRect(origin: .zero, size: size))
        return UIGraphicsGetImageFromCurrentImageContext()
    }
    func normalizedRGB() -> UIImage? {
        guard let cgImage = self.cgImage else { return nil }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(
            data: nil,
            width: cgImage.width,
            height: cgImage.height,
            bitsPerComponent: 8,
            bytesPerRow: cgImage.width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        guard let ctx = context else { return nil }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))
        guard let outCG = ctx.makeImage() else { return nil }
        return UIImage(cgImage: outCG)
    }
}
