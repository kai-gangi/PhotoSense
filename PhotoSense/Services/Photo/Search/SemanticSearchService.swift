//
//  SemanticSearchService.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//

import Foundation
import CoreData
import NaturalLanguage

/// Searches photos by semantic scene labels using NLEmbedding similarity.
final class SemanticSearchService {
    static let shared = SemanticSearchService()
    private init() {}
    /// Searches photos by semantic description (NLEmbedding similarity to scene labels).
    func search(query: String, limit: Int = 50, threshold: Float = 0.7) async -> [PhotoMetadata] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        let context = PersistenceController.shared.container.viewContext
        let allPhotos: [PhotoMetadata] = await context.perform {
            let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            request.predicate = NSPredicate(format: "semanticLabels != nil AND semanticLabels != ''")
            request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
            return (try? context.fetch(request)) ?? []
        }
        var matches: [PhotoMetadata] = []
        guard let embedding = NLEmbedding.wordEmbedding(for: NLLanguage.english) else { return [] }
        let queryVec = embedding.vector(for: query.lowercased())
        for photo in allPhotos {
            guard let tags = photo.semanticLabels else { continue }
            let tagList = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            var maxSim: Float = 0
            for tag in tagList {
                if let tagVec = embedding.vector(for: tag.lowercased()), let queryVec = queryVec {
                    let sim = cosineSimilarity(a: tagVec, b: queryVec)
                    if sim > maxSim { maxSim = sim }
                }
            }
            if maxSim >= threshold {
                matches.append(photo)
                if matches.count >= limit { break }
            }
        }
        return matches
    }
    /// Computes cosine similarity between two vectors.
    private func cosineSimilarity(a: [Double], b: [Double]) -> Float {
        guard a.count == b.count else { return 0 }
        let dot = zip(a, b).map(*).reduce(0, +)
        let normA = sqrt(a.map { $0 * $0 }.reduce(0, +))
        let normB = sqrt(b.map { $0 * $0 }.reduce(0, +))
        guard normA > 0, normB > 0 else { return 0 }
        return Float(dot / (normA * normB))
    }
}
