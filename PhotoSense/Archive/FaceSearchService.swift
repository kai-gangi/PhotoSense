//////
//////  FaceSearchService.swift
//////  PhotoSense
//////
////
////import UIKit
////import os.log
////import CoreData
////
////class FaceSearchService {
////    private let logger = Logger(subsystem: "com.photosense", category: "FaceSearchService")
////    private let embeddingManager = FaceEmbeddingManager()
////    
////    static let `default` = FaceSearchService()
////    
////    func findMatchingFaces(for photoId: String) async -> [PhotoMetadata] {
////        let context = PersistenceController.shared.context
////        
////        guard let queryPhoto = try? context.fetch(PhotoMetadata.fetchRequest())
////            .first(where: { $0.id == photoId }) else {
////            logger.error("Could not find metadata for query photo")
////            return []
////        }
////        
////        if queryPhoto.faceEmbedding == nil {
////            logger.info("Generating embedding for query photo...")
////            embeddingManager.runEmbeddingBatch(limit: 1)
////        }
////        
////        guard let queryEmbedding = queryPhoto.faceEmbeddingVector else {
////            logger.info("Query photo has no embedding.")
////            return []
////        }
////        
////        let fetch: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
////        fetch.predicate = NSPredicate(format: "faceEmbedding != nil AND id != %@", photoId)
////        
////        let all = (try? context.fetch(fetch)) ?? []
////        
////        let matches = all
////            .compactMap { ($0, cosineSimilarity(queryEmbedding, $0.faceEmbeddingVector!)) }
////            .sorted { $0.1 > $1.1 }
////            .prefix(20)
////            .map { $0.0 }
////        
////        return matches
////    }
////    
////    func findSimilarFaces(uploadedImage: UIImage) async -> [PhotoMetadata] {
////        guard let queryEmbedding = embeddingManager.embeddingForUIImage(uploadedImage) else {
////            logger.info("Could not detect face in uploaded image")
////            return []
////        }
////        
////        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
////        request.predicate = NSPredicate(format: "faceEmbedding != nil")
////        
////        let photos = (try? PersistenceController.shared.context.fetch(request)) ?? []
////        var scored: [(photo: PhotoMetadata, similarity: Float)] = []
////        
////        for (i, meta) in photos.enumerated() {
////            guard let vector = meta.faceEmbeddingVector else { continue }
////            let sim = cosineSimilarity(queryEmbedding, vector)
////            scored.append((meta, sim))
////            
////            if i % 100 == 0 {
////                logger.info("Processed \(i)/\(photos.count) embeddings")
////            }
////        }
////        
////        let matches = scored
////            .filter { $0.similarity >= 0.65 }
////            .sorted { $0.similarity > $1.similarity }
////            .prefix(20)
////            .map { $0.photo }
////        
////        return Array(matches)
////    }
////    
////    private func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
////        guard a.count == b.count else { return 0 }
////        var dot: Float = 0, magA: Float = 0, magB: Float = 0
////        for i in 0..<a.count {
////            dot += a[i] * b[i]
////            magA += a[i] * a[i]
////            magB += b[i] * b[i]
////        }
////        let denom = sqrt(magA) * sqrt(magB)
////        return denom > 0 ? dot / denom : 0
////    }
////}
//
//import CoreData
//import Foundation
//import os.log
//final class FaceSearchService {
//    private let repo: PhotoRepository
//    private let embeddingManager = FaceEmbeddingManager()
//
//    init(repo: PhotoRepository) {
//        self.repo = repo
//    }
//
//    func findMatchingFaces(for id: String) async -> [PhotoMetadata] {
//        guard let query = await repo.fetchPhoto(id: id),
//              let embedding = query.faceEmbeddingVector
//        else { return [] }
//
//        // Fetch all candidates from repo (they already come from Core Data)
//        let all = await repo.fetchSimilarGroups() // Example usage
//
//        // Compute similarity...
//        return []
//    }
//}
//
////final class FaceSearchService {
////    private let embeddingManager = FaceEmbeddingManager()
////
////    static let `default` = FaceSearchService()
////
////    /// Matches the top 20 closest faces to a reference photo.
////    func findMatchingFaces(for photoId: String) async -> [PhotoMetadata] {
////
////        // Always use a background context for heavy reads
////        let ctx = PersistenceController.shared.newBackgroundContext()
////
////        return await ctx.perform {
////
////            // MARK: 1. Load the target photo
////            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
////            req.predicate = NSPredicate(format: "id == %@", photoId)
////
////            let queryPhoto: PhotoMetadata?
////            do {
////                queryPhoto = try ctx.fetch(req).first
////            } catch {
////                return []
////            }
////
////            guard let photo = queryPhoto else {
////                return []
////            }
////
////            // Generate embedding if needed
////            if photo.faceEmbedding == nil {
////                self.embeddingManager.runEmbeddingBatch(limit: 1)
////            }
////
////            guard let queryEmbedding = photo.faceEmbeddingVector else {
////                return []
////            }
////
////
////            // MARK: 2. Fetch all candidate photos with embeddings
////            let fetchCandidates: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
////            fetchCandidates.predicate = NSPredicate(
////                format: "faceEmbedding != nil AND id != %@", photoId
////            )
////
////            let candidates: [PhotoMetadata]
////            do {
////                candidates = try ctx.fetch(fetchCandidates)
////            } catch {
////                self.logger.error("Failed to fetch candidate photos: \(error.localizedDescription)")
////                return []
////            }
////
////
////            // MARK: 3. Compute cosine scores
////            var scored: [(photo: PhotoMetadata, similarity: Float)] = []
////            scored.reserveCapacity(candidates.count)
////
////            for candidate in candidates {
////                guard let vec = candidate.faceEmbeddingVector else { continue }
////                let sim = self.cosineSimilarity(queryEmbedding, vec)
////                scored.append((candidate, sim))
////            }
////
////
////            // MARK: 4. Sort & trim top 20
////            let sorted = scored.sorted { lhs, rhs in
////                lhs.similarity > rhs.similarity
////            }
////
////            let topMatches = sorted.prefix(20).map { $0.photo }
////
////            self.logger.info("Face match completed: \(topMatches.count) matches")
////            return topMatches
////        }
////    }
////
////
////    // MARK: - Cosine Similarity
////
////    private func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
////        guard a.count == b.count else { return 0 }
////
////        var dot: Float = 0
////        var ma: Float = 0
////        var mb: Float = 0
////
////        for i in 0..<a.count {
////            let x = a[i]
////            let y = b[i]
////            dot += x * y
////            ma += x * x
////            mb += y * y
////        }
////
////        let denom = sqrt(ma) * sqrt(mb)
////        return denom > 0 ? dot / denom : 0
////    }
////}
