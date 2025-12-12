//
/// Finds photos with similar face embeddings.
final class FaceSearchService {
    static let shared = FaceSearchService()
    private init() {}
    /// Finds photos with faces similar to the query embedding.
    func findSimilarFaces(
        to queryEmbedding: [Float],
        threshold: Float = 0.7,
        context: NSManagedObjectContext
    ) -> [PhotoMetadata] {
        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        request.predicate = NSPredicate(format: "faceEmbedding != nil")
        guard let allPhotos = try? context.fetch(request) else { return [] }
        if allPhotos.isEmpty { return [] }
        var scored: [(PhotoMetadata, Float)] = []
        for photo in allPhotos {
            guard let embedding = photo.faceEmbeddingVector else { continue }
            let similarity = cosineSimilarity(queryEmbedding, embedding)
            if similarity >= threshold {
                scored.append((photo, similarity))
            }
        }
        return scored
            .sorted { $0.1 > $1.1 }
            .map { $0.0 }
    }
    /// Computes cosine similarity between two vectors.
    private func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count else { return 0 }
        let dot = zip(a, b).map(*).reduce(0, +)
        let normA = sqrt(a.map { $0 * $0 }.reduce(0, +))
        let normB = sqrt(b.map { $0 * $0 }.reduce(0, +))
        guard normA > 0, normB > 0 else { return 0 }
        return dot / (normA * normB)
    }
}
                scored.append((photo, similarity))
                print("  ✓ Photo \(photo.id.prefix(8))... similarity: \(String(format: "%.3f", similarity))")
            }
        }
        
        print("📊 \(scored.count) photos passed threshold \(threshold)")
        
        // Sort by similarity (highest first) - no limit
        return scored
            .sorted { $0.1 > $1.1 }
            .map { $0.0 }
    }
    
    // MARK: - Search by Face Image
    
    /// Search by uploading a face image (convenience for ToolExecutor)
    func findSimilarFaces(uploadedImage: UIImage, threshold: Float = 0.7) async -> [PhotoMetadata] {
        print("🔍 Starting face search from uploaded image...")
        
        guard let embedding = await FaceEmbeddingService.shared?.extractFaceEmbedding(from: uploadedImage) else {
            print("❌ Could not extract face embedding from uploaded image")
            return []
        }
        
        print("✅ Query embedding generated: \(embedding.count) dimensions")
        
        let context = PersistenceController.shared.container.viewContext
        let capturedThreshold = threshold
        let capturedEmbedding = embedding
        
        let results = await context.perform {
            self.findSimilarFaces(to: capturedEmbedding, threshold: capturedThreshold, context: context)
        }
        
        print("✅ Found \(results.count) similar faces")
        return results
    }
    
    /// Search by uploading a face image
    func searchByFace(
        image: UIImage,
        threshold: Float = 0.7,
        context: NSManagedObjectContext
    ) async -> [PhotoMetadata] {
        
        guard let embedding = await FaceEmbeddingService.shared?.extractFaceEmbedding(from: image) else {
            return []
        }
        
        return findSimilarFaces(to: embedding, threshold: threshold, context: context)
    }
    
    // MARK: - Find Photos of Same Person
    
    /// Given a photo with a face, find other photos of the same person
    func findPhotosOfSamePerson(
        as photo: PhotoMetadata,
        threshold: Float = 0.7,
        context: NSManagedObjectContext
    ) -> [PhotoMetadata] {
        
        guard let queryEmbedding = photo.faceEmbeddingVector else { return [] }
        
        return findSimilarFaces(to: queryEmbedding, threshold: threshold, context: context)
            .filter { $0.id != photo.id } // Exclude the query photo itself
    }
    
    // MARK: - Group Photos by Face (Clustering)
    
    /// Group all photos with faces into clusters (people)
    func clusterFaces(
        threshold: Float = 0.7,
        context: NSManagedObjectContext
    ) -> [[PhotoMetadata]] {
        
        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        request.predicate = NSPredicate(format: "faceEmbedding != nil")
        
        guard let allPhotos = try? context.fetch(request), !allPhotos.isEmpty else {
            return []
        }
        
        var clusters: [[PhotoMetadata]] = []
        var assigned = Set<String>()
        
        for photo in allPhotos {
            guard !assigned.contains(photo.id),
                  let embedding = photo.faceEmbeddingVector else { continue }
            
            // Find all similar faces
            var cluster = [photo]
            assigned.insert(photo.id)
            
            for other in allPhotos {
                guard !assigned.contains(other.id),
                      let otherEmbedding = other.faceEmbeddingVector else { continue }
                
                let similarity = cosineSimilarity(embedding, otherEmbedding)
                if similarity >= threshold {
                    cluster.append(other)
                    assigned.insert(other.id)
                }
            }
            
            clusters.append(cluster)
        }
        
        // Sort clusters by size (largest first)
        return clusters.sorted { $0.count > $1.count }
    }
    
    // MARK: - Cosine Similarity (Accelerate-optimized)
    
    private func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        
        var dot: Float = 0
        var normA: Float = 0
        var normB: Float = 0
        
        // Use Accelerate for SIMD performance
        vDSP_dotpr(a, 1, b, 1, &dot, vDSP_Length(a.count))
        vDSP_dotpr(a, 1, a, 1, &normA, vDSP_Length(a.count))
        vDSP_dotpr(b, 1, b, 1, &normB, vDSP_Length(b.count))
        
        let denom = sqrt(normA) * sqrt(normB)
        return denom > 0 ? dot / denom : 0
    }
}
