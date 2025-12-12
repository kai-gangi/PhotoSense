import Foundation
import CoreML
import CoreData
import Vision
import Photos
import UIKit
import os.log

final class ChatSceneClassifier {

    private let logger = Logger(subsystem: "com.photosense", category: "ChatSceneClassifier")
    private let faceRecognition = ChatFaceRecognitionService()
    private let sceneModel = CoreMLSceneModel()
    private let persistence = PersistenceController.shared

    // MARK: - Load Scene Embedding

    private func loadSceneEmbedding(for id: String) -> [Float]? {
        let ctx = persistence.container.viewContext   // SAFE: read-only fetches are allowed
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", id)

        return (try? ctx.fetch(req).first)?.sceneEmbeddingVector
    }

    private func loadFaceEmbedding(for id: String) -> [Float]? {
        let ctx = persistence.container.viewContext
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", id)

        return (try? ctx.fetch(req).first)?.faceEmbeddingVector
    }

    // MARK: - Semantic Query Search

    func searchBySemanticQuery(_ query: String, photoIds: [String]) async -> [String] {
        let lowered = query.lowercased()
        var matches: [String] = []

        for id in photoIds {
            guard let image = await loadImage(id),
                  let cg = image.cgImage else { continue }

            let labels = await classifyLabels(for: cg)
            if labels.contains(where: { $0.contains(lowered) }) {
                matches.append(id)
            }
        }
        return matches
    }

    private func classifyLabels(for cgImage: CGImage) async -> [String] {
        await withCheckedContinuation { cont in
            let req = VNClassifyImageRequest { req, _ in
                let results = (req.results as? [VNClassificationObservation]) ?? []
                let topLabels = results.prefix(5).map { $0.identifier.lowercased() }
                cont.resume(returning: topLabels)
            }

            let handler = VNImageRequestHandler(cgImage: cgImage)
            try? handler.perform([req])
        }
    }

    // MARK: - Load Image From PHAsset

    func loadImage(_ id: String) async -> UIImage? {
        await withCheckedContinuation { continuation in

            let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
            guard let asset = fetch.firstObject else {
                continuation.resume(returning: nil)
                return
            }

            let options = PHImageRequestOptions()
            options.isSynchronous = false
            options.deliveryMode = .highQualityFormat
            options.resizeMode = .fast

            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 512, height: 512),
                contentMode: .aspectFit,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }

    // MARK: - Similarity Search

    func findSimilarPhotos(
        referencePhotoId: String,
        candidatePhotoIds: [String],
        threshold: Float = 0.75,
        includeFaceMatching: Bool = true
    ) async -> [(id: String, similarity: Float)] {

        guard let refScene = loadSceneEmbedding(for: referencePhotoId) else {
            logger.error("Missing sceneEmbedding for \(referencePhotoId)")
            return []
        }

        var sceneMatches: [(id: String, similarity: Float)] = []

        for id in candidatePhotoIds {
            guard let emb = loadSceneEmbedding(for: id) else { continue }
            let sim = cosine(refScene, emb)
            if sim >= threshold {
                sceneMatches.append((id, sim))
            }
        }

        var combined: [String: Float] = Dictionary(
            uniqueKeysWithValues: sceneMatches.map { ($0.id, $0.similarity) }
        )

        // Optional face pass
        if includeFaceMatching {
            let faceMatches = await faceRecognition.findPhotosWithSimilarFaces(
                referencePhotoId: referencePhotoId,
                candidatePhotoIds: candidatePhotoIds
            )

            for face in faceMatches {
                let prior = combined[face.id] ?? 0
                let boosted = max(prior, face.similarity)
                combined[face.id] = boosted * (prior > 0 ? 1.08 : 1.0)
            }
        }

        return combined
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
    }

    // MARK: - Vision Fallback

    func visionFeatures(for image: UIImage) async -> [Float]? {
        guard let cgImage = image.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            let req = VNGenerateImageFeaturePrintRequest { req, _ in
                guard let fp = (req.results as? [VNFeaturePrintObservation])?.first else {
                    continuation.resume(returning: nil)
                    return
                }
                let data = fp.data
                guard data.count % MemoryLayout<Float>.size == 0 else {
                    continuation.resume(returning: nil)
                    return
                }
                let floats = data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
                continuation.resume(returning: floats)
            }

            try? VNImageRequestHandler(cgImage: cgImage).perform([req])
        }
    }

    private func cosine(_ a: [Float], _ b: [Float]) -> Float {
        var dot: Float = 0
        var ma: Float = 0
        var mb: Float = 0

        for i in 0..<a.count {
            let x = a[i], y = b[i]
            dot += x * y
            ma += x * x
            mb += y * y
        }

        let denom = sqrt(ma) * sqrt(mb)
        return denom > 0 ? dot / denom : 0
    }
}
