import Foundation
import Vision
import CoreML
import UIKit

/// Extracts face embeddings from images using MobileFaceNet.
final class FaceEmbeddingService {
    static let shared = FaceEmbeddingService()
    private let model: VNCoreMLModel
    private init?() {
        guard let mlModel = try? MobileFaceNet(configuration: MLModelConfiguration()).model,
              let vnModel = try? VNCoreMLModel(for: mlModel) else {
            return nil
        }
        self.model = vnModel
    }
    /// Extracts a face embedding from the given image.
    func extractFaceEmbedding(from image: UIImage) async -> [Float]? {
        guard let cg = image.cgImage else { return nil }
        let faceRequest = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: cg, orientation: .up)
        do {
            try handler.perform([faceRequest])
        } catch {
            return nil
        }
        guard let faces = faceRequest.results, !faces.isEmpty else { return nil }
        guard let face = faces.first else { return nil }
        let landmarksRequest = VNDetectFaceLandmarksRequest()
        let landmarksHandler = VNImageRequestHandler(cgImage: cg, orientation: .up)
        do {
            try landmarksHandler.perform([landmarksRequest])
        } catch {
            return nil
        }
        guard let landmarksResults = landmarksRequest.results as? [VNFaceObservation],
              let landmarkFace = landmarksResults.first else {
            // fallback to bounding box crop
            guard let faceImage = cropFace(from: cg, observation: face) else {
                print("❌ Failed to crop face")
                return nil
            }
            print("✅ Cropped face: \(faceImage.width)x\(faceImage.height)")
            return await runEmbeddingModel(on: faceImage)
        }

        // Step 3: Align face using eyes
        guard let aligned = alignFace(from: cg, observation: landmarkFace) else {
            print("❌ Failed to align face")
            // fallback to bounding box crop
            guard let faceImage = cropFace(from: cg, observation: face) else {
                print("❌ Failed to crop face")
                return nil
            }
            print("✅ Cropped face: \(faceImage.width)x\(faceImage.height)")
            return await runEmbeddingModel(on: faceImage)
        }
        print("✅ Aligned face: \(aligned.width)x\(aligned.height)")
        return await runEmbeddingModel(on: aligned)
        // MARK: - Face Alignment

        /// Aligns the face so the eyes are horizontal, then crops tightly around the face.
        func alignFace(from cg: CGImage, observation: VNFaceObservation) -> CGImage? {
            guard let landmarks = observation.landmarks,
                  let leftEye = landmarks.leftEye, let rightEye = landmarks.rightEye else {
                return nil
            }

            // Get eye centers in image coordinates
            func eyeCenter(_ points: [CGPoint]) -> CGPoint {
                let sum = points.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
                return CGPoint(x: sum.x / CGFloat(points.count), y: sum.y / CGFloat(points.count))
            }
            let left = eyeCenter(leftEye.normalizedPoints)
            let right = eyeCenter(rightEye.normalizedPoints)

            // Convert normalized points to image coordinates
            let width = CGFloat(cg.width)
            let height = CGFloat(cg.height)
            let boundingBox = observation.boundingBox
            let faceRect = CGRect(
                x: boundingBox.minX * width,
                y: (1 - boundingBox.maxY) * height,
                width: boundingBox.width * width,
                height: boundingBox.height * height
            )
            func denorm(_ p: CGPoint) -> CGPoint {
                CGPoint(
                    x: faceRect.origin.x + p.x * faceRect.width,
                    y: faceRect.origin.y + (1 - p.y) * faceRect.height
                )
            }
            let leftPt = denorm(left)
            let rightPt = denorm(right)

            // Compute angle to rotate so eyes are horizontal
            let dx = rightPt.x - leftPt.x
            let dy = rightPt.y - leftPt.y
            let angle = atan2(dy, dx)

            // Center between eyes
            let center = CGPoint(x: (leftPt.x + rightPt.x) / 2, y: (leftPt.y + rightPt.y) / 2)

            // Desired output size
            let outputSize = CGSize(width: 160, height: 160)
            let eyeDist = hypot(dx, dy)
            let scale = 0.5 * outputSize.width / eyeDist

            // Affine transform: translate center to output center, scale, then rotate
            var transform = CGAffineTransform.identity
            transform = transform.translatedBy(x: outputSize.width / 2, y: outputSize.height / 2)
            transform = transform.scaledBy(x: scale, y: scale)
            transform = transform.rotated(by: -angle)
            transform = transform.translatedBy(x: -center.x, y: -center.y)

            // Draw the aligned face
            UIGraphicsBeginImageContextWithOptions(outputSize, false, 1.0)
            guard let ctx = UIGraphicsGetCurrentContext() else { return nil }
            ctx.concatenate(transform)
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: CGFloat(cg.width), height: CGFloat(cg.height)))
            let aligned = UIGraphicsGetImageFromCurrentImageContext()?.cgImage
            UIGraphicsEndImageContext()
            return aligned
        }
    }

    // MARK: - Crop + Align Face

    private func cropFace(from cg: CGImage, observation: VNFaceObservation) -> CGImage? {
        let boundingBox = observation.boundingBox

        let width = CGFloat(cg.width)
        let height = CGFloat(cg.height)
        
        // Expand bounding box slightly to include more context
        let expansion: CGFloat = 0.3
        let expandedBox = CGRect(
            x: max(0, boundingBox.minX - boundingBox.width * expansion),
            y: max(0, boundingBox.minY - boundingBox.height * expansion),
            width: min(1 - boundingBox.minX + boundingBox.width * expansion, boundingBox.width * (1 + 2 * expansion)),
            height: min(1 - boundingBox.minY + boundingBox.height * expansion, boundingBox.height * (1 + 2 * expansion))
        )

        let rect = CGRect(
            x: expandedBox.minX * width,
            y: (1 - expandedBox.maxY) * height,
            width: expandedBox.width * width,
            height: expandedBox.height * height
        )

        return cg.cropping(to: rect)
    }

    // MARK: - Run CoreML

    private func runEmbeddingModel(on face: CGImage) async -> [Float]? {
        let request = VNCoreMLRequest(model: model)
        request.imageCropAndScaleOption = .scaleFill
        
        let handler = VNImageRequestHandler(cgImage: face, orientation: .up)

        do {
            try handler.perform([request])
        } catch {
            print("❌ Embedding model failed:", error)
            return nil
        }

        guard let result = request.results?.first as? VNCoreMLFeatureValueObservation,
              let mlArray = result.featureValue.multiArrayValue else {
            print("❌ No feature value from model")
            return nil
        }
        
        let embedding = convertAndNormalize(mlArray)
        print("✅ Generated embedding with \(embedding.count) dimensions")
        return embedding
    }

    // MARK: - Normalize & Convert

    private func convertAndNormalize(_ arr: MLMultiArray) -> [Float] {
        let ptr = UnsafeMutablePointer<Float>(OpaquePointer(arr.dataPointer))
        let count = arr.count

        var v = Array(UnsafeBufferPointer(start: ptr, count: count))

        // L2 norm
        let norm = sqrt(v.reduce(0) { $0 + $1 * $1 })
        if norm > 0 {
            v = v.map { $0 / norm }
        }
        return v
    }
}
