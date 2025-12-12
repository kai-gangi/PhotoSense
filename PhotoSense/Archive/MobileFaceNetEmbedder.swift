import Foundation
import Vision
import CoreML
import UIKit
import os.log

final class MobileFaceNetEmbedder {

    private let logger = Logger(subsystem: "com.photosense", category: "MobileFaceNetEmbedder")
    private let model: VNCoreMLModel

    /// Accept the *already loaded* VNCoreMLModel
    init(model: VNCoreMLModel) {
        self.model = model
    }

    /// Convert output MLMultiArray → [Float]
    private func toFloatArray(_ array: MLMultiArray) -> [Float] {
        let count = array.count
        var result = [Float](repeating: 0, count: count)

        // Get raw pointer to MLMultiArray storage
        let ptr = array.dataPointer.assumingMemoryBound(to: Float.self)

        // Copy memory safely into Swift array
        for i in 0..<count {
            result[i] = ptr[i]
        }

        return result
    }


    /// Compute a 128D embedding for a cropped face
    func computeEmbedding(from face: CGImage) -> [Float]? {
        let request = VNCoreMLRequest(model: model)
        request.imageCropAndScaleOption = .scaleFill

        let handler = VNImageRequestHandler(cgImage: face, options: [:])

        do {
            try handler.perform([request])
        } catch {
            logger.error("Embedding request failed: \(error.localizedDescription)")
            return nil
        }

        guard
            let obs = request.results?.first as? VNCoreMLFeatureValueObservation,
            let array = obs.featureValue.multiArrayValue
        else {
            logger.error("Output not MLMultiArray")
            return nil
        }

        return toFloatArray(array)
    }
}
