import Foundation
import CoreData

final class ChatFaceRecognitionService {

    /// Find photos similar to the reference photo based on face embeddings.
    func findPhotosWithSimilarFaces(
        referencePhotoId: String,
        candidatePhotoIds: [String]
    ) async -> [(id: String, similarity: Float)] {

        guard let refVec = getEmbedding(for: referencePhotoId) else { return [] }

        var results: [(id: String, similarity: Float)] = []

        for id in candidatePhotoIds {
            guard let candVec = getEmbedding(for: id) else { continue }

            let sim = cosine(refVec, candVec)
            if sim >= 0.65 {
                results.append((id: id, similarity: sim))
            }
        }

        return results.sorted { lhs, rhs in
            lhs.similarity > rhs.similarity
        }
    }


    // MARK: - Load embeddings from Core Data

    private func getEmbedding(for photoId: String) -> [Float]? {
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", photoId)

        let ctx = PersistenceController.shared.container.viewContext
        guard
            let metadata = (try? ctx.fetch(req))?.first,
            let vector = metadata.faceEmbeddingVector
        else {
            return nil
        }

        return vector
    }

    // MARK: - Cosine similarity

    private func cosine(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count else { return 0 }

        var dot: Float = 0
        var magA: Float = 0
        var magB: Float = 0

        for i in 0..<a.count {
            let x = a[i]
            let y = b[i]
            dot += x * y
            magA += x * x
            magB += y * y
        }

        let denom = (sqrt(magA) * sqrt(magB))
        return denom > 0 ? dot / denom : 0
    }
}
