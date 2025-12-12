////
////  SimilarityManager.swift
////  PhotoSense
////
////  Combined duplicate + face-similar + scene-similar grouping
////
//
//import Foundation
//import CoreData
//import os.log
//
//final class SimilarityManager {
//
//    // MARK: - Properties
//
//    private let context: NSManagedObjectContext
//    private let logger = Logger(subsystem: "com.photosense", category: "SimilarityManager")
//
//    /// Tune these thresholds as needed
//    private let faceSimilarityThreshold: Float = 0.80
//    private let sceneSimilarityThreshold: Float = 0.85
//
//    // MARK: - Init
//
//    init(context: NSManagedObjectContext = PersistenceController.shared.newBackgroundContext()) {
//        self.context = context
//    }
//
//    // MARK: - Public API
//
//    /// Run all grouping passes. Call this from a background Task.
//    /// Example:
//    /// Task.detached { SimilarityManager().processAll() }
//    func processAll(faceBatchSize: Int = 100, sceneBatchSize: Int = 150) {
//        logger.info("🚀 Starting similarity processing pipeline")
//
//        processDuplicatesAll()
//        processFaceSimilarBatch(limit: faceBatchSize)
//        processSceneSimilarBatch(limit: sceneBatchSize)
//
//        if context.hasChanges {
//            do {
//                try context.save()
//                logger.info("💾 Saved all similarity group changes.")
//            } catch {
//                logger.error("❌ Error saving similarity changes: \(error.localizedDescription)")
//            }
//        } else {
//            logger.info("ℹ️ No similarity changes to save.")
//        }
//
//        logger.info("✅ Finished similarity processing pipeline")
//    }
//
//    // MARK: - STEP 1: Duplicate Groups (hash-based)
//
//    /// Group photos by duplicateHash into "duplicate" SimilarityGroups.
//    /// This is cheap and can be run over the full dataset.
//    func processDuplicatesAll() {
//        logger.info("📦 Processing duplicates (hash-based)")
//
//        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//        request.predicate = NSPredicate(
//            format: "duplicateHash != nil AND group == nil"
//        )
//
//        guard let photos = try? context.fetch(request), !photos.isEmpty else {
//            logger.info("✨ No ungrouped photos with duplicateHash.")
//            return
//        }
//
//        // Group by hash
//        let byHash = Dictionary(grouping: photos) { (meta: PhotoMetadata) -> String in
//            meta.similarityHash ?? ""
//        }.filter { !$0.key.isEmpty && $0.value.count > 1 }
//
//        guard !byHash.isEmpty else {
//            logger.info("ℹ️ No duplicate hashes with >1 photo.")
//            return
//        }
//
//        for (_, groupPhotos) in byHash {
//            createDuplicateGroup(with: groupPhotos)
//        }
//
//        logger.info("✅ Created \(byHash.count) duplicate groups.")
//    }
//
//    private func createDuplicateGroup(with photos: [PhotoMetadata]) {
//        let group = SimilarityGroup(context: context)
//        group.id = UUID()
//        group.type = "duplicate"
//        group.lastUpdated = Date()
//
//        // Optional: use first scene embedding as representative (if you want)
//        if let first = photos.first?.sceneEmbeddingVector {
//            group.setRepresentativeEmbedding(first)
//        }
//
//        for photo in photos {
//            group.addPhoto(photo)
//        }
//
//        logger.info("📁 Duplicate group created with \(photos.count) photos.")
//    }
//
//    // MARK: - STEP 2: Face-Similar Groups
//
//    /// Incrementally process a batch of photos that:
//    /// - have faceEmbedding
//    /// - have no group yet
//    func processFaceSimilarBatch(limit: Int) {
//        let photos = fetchUngroupedPhotosWithFace(limit: limit)
//
//        guard !photos.isEmpty else {
//            logger.info("✨ No ungrouped photos with face embeddings.")
//            return
//        }
//
//        logger.info("🔄 Processing \(photos.count) photos for FACE similarity groups…")
//
//        for photo in photos {
//            processPhoto(photo, kind: .face)
//        }
//    }
//
//    private func fetchUngroupedPhotosWithFace(limit: Int) -> [PhotoMetadata] {
//        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//        request.predicate = NSPredicate(format: "faceEmbedding != nil AND group == nil")
//        request.fetchLimit = limit
//        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
//
//        do {
//            return try context.fetch(request)
//        } catch {
//            logger.error("Failed to fetch ungrouped face photos: \(error.localizedDescription)")
//            return []
//        }
//    }
//
//    // MARK: - STEP 3: Scene-Similar Groups
//
//    /// Incrementally process a batch of photos that:
//    /// - have sceneEmbedding
//    /// - have no group yet
//    func processSceneSimilarBatch(limit: Int) {
//        let photos = fetchUngroupedPhotosWithScene(limit: limit)
//
//        guard !photos.isEmpty else {
//            logger.info("✨ No ungrouped photos with scene embeddings.")
//            return
//        }
//
//        logger.info("🔄 Processing \(photos.count) photos for SCENE similarity groups…")
//
//        for photo in photos {
//            processPhoto(photo, kind: .scene)
//        }
//    }
//
//    private func fetchUngroupedPhotosWithScene(limit: Int) -> [PhotoMetadata] {
//        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//        request.predicate = NSPredicate(format: "sceneEmbedding != nil AND group == nil")
//        request.fetchLimit = limit
//        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
//
//        do {
//            return try context.fetch(request)
//        } catch {
//            logger.error("Failed to fetch ungrouped scene photos: \(error.localizedDescription)")
//            return []
//        }
//    }
//
//    // MARK: - Core Grouping Logic (Shared for face + scene)
//
//    private enum EmbeddingKind {
//        case face
//        case scene
//    }
//
//    /// Process a single photo for a given embedding kind:
//    /// - Find best matching existing "similar" group
//    /// - If similarity above threshold → add to that group
//    /// - Else → create a new "similar" group
//    private func processPhoto(_ photo: PhotoMetadata, kind: EmbeddingKind) {
//        guard let embedding = embeddingVector(for: photo, kind: kind) else {
//            logger.error("Photo \(photo.id) has no embeddingVector for kind \(String(describing: kind))")
//            return
//        }
//
//        let groups = fetchSimilarGroups()
//
//        var bestGroup: SimilarityGroup?
//        var bestSimilarity: Float = -1
//
//        for group in groups {
//            guard let rep = group.representativeEmbeddingVector else { continue }
//
//            let sim = cosineSimilarity(a: embedding, b: rep)
//            if sim > bestSimilarity {
//                bestSimilarity = sim
//                bestGroup = group
//            }
//        }
//
//        let threshold = (kind == .face) ? faceSimilarityThreshold : sceneSimilarityThreshold
//
//        if let group = bestGroup, bestSimilarity >= threshold {
//            add(photo, to: group, newEmbedding: embedding)
//            logger.info("📁 Added photo \(photo.id) to SIMILAR group \(group.id.uuidString) (sim: \(bestSimilarity))")
//        } else {
//            createNewSimilarGroup(with: photo, embedding: embedding)
//            logger.info("🆕 Created new SIMILAR group for photo \(photo.id)")
//        }
//    }
//
//    private func embeddingVector(for photo: PhotoMetadata, kind: EmbeddingKind) -> [Float]? {
//        switch kind {
//        case .face:
//            return photo.faceEmbeddingVector
//        case .scene:
//            return photo.sceneEmbeddingVector
//        }
//    }
//
//    private func fetchSimilarGroups() -> [SimilarityGroup] {
//        let request: NSFetchRequest<SimilarityGroup> = SimilarityGroup.fetchRequest()
//        request.predicate = NSPredicate(format: "type == %@", "similar")
//        request.sortDescriptors = [NSSortDescriptor(key: "lastUpdated", ascending: false)]
//
//        do {
//            return try context.fetch(request)
//        } catch {
//            logger.error("Failed to fetch similar groups: \(error.localizedDescription)")
//            return []
//        }
//    }
//
//    private func add(_ photo: PhotoMetadata, to group: SimilarityGroup, newEmbedding: [Float]) {
//        group.addPhoto(photo)
//        group.lastUpdated = Date()
//
//        // Optional: update representative embedding to the running average
//        if let currentRep = group.representativeEmbeddingVector {
//            let updated = averageVectors(currentRep, newEmbedding)
//            group.setRepresentativeEmbedding(updated)
//        } else {
//            group.setRepresentativeEmbedding(newEmbedding)
//        }
//    }
//
//    private func createNewSimilarGroup(with photo: PhotoMetadata, embedding: [Float]) {
//        let group = SimilarityGroup(context: context)
//        group.id = UUID()
//        group.type = "similar"
//        group.lastUpdated = Date()
//        group.setRepresentativeEmbedding(embedding)
//        group.addPhoto(photo)
//    }
//
//    // MARK: - Math Helpers
//
//    func cosineSimilarity(a: [Float], b: [Float]) -> Float {
//        guard a.count == b.count, a.count > 0 else { return 0 }
//
//        var dot: Float = 0
//        var magA: Float = 0
//        var magB: Float = 0
//
//        for i in 0..<a.count {
//            let x = a[i]
//            let y = b[i]
//            dot += x * y
//            magA += x * x
//            magB += y * y
//        }
//
//        let denom = (sqrt(magA) * sqrt(magB))
//        if denom == 0 { return 0 }
//        return dot / denom
//    }
//
//    private func averageVectors(_ a: [Float], _ b: [Float]) -> [Float] {
//        guard a.count == b.count, a.count > 0 else { return a }
//        var result = [Float](repeating: 0, count: a.count)
//        for i in 0..<a.count {
//            result[i] = (a[i] + b[i]) / 2.0
//        }
//        return result
//    }
//}
//
//extension SimilarityManager {
//
//    func groupDuplicates(progress: WarmupProgressManager) async {
//        let all = fetchAllPhotosWithDuplicateHash()
//        guard !all.isEmpty else { return }
//
//        // 🚀 Update start
//        await MainActor.run {
//            progress.update(phase: "Grouping Duplicates…", progress: 0)
//        }
//
//        let groups = Dictionary(grouping: all) { $0.similarityHash ?? "" }
//        let total = max(1, groups.count)
//        var index = 0
//
//        for (_, list) in groups {
//            if list.count < 2 { continue }
//
//            let group = SimilarityGroup(context: context)
//            group.id = UUID()
//            group.type = "duplicate"
//
//            for p in list { group.addPhoto(p) }
//
//            index += 1
//            let progressValue = Double(index) / Double(total)
//
//            // 🔧 Update progress safely
//            await MainActor.run {
//                progress.update(
//                    phase: "Grouping Duplicates…",
//                    progress: progressValue
//                )
//            }
//        }
//
//        try? context.save()
//    }
//
//
//    func fetchAllPhotosWithDuplicateHash() -> [PhotoMetadata] {
//        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//        req.predicate = NSPredicate(format: "duplicateHash != nil")
//        return (try? context.fetch(req)) ?? []
//    }
//}
//extension SimilarityManager {
//
//    func countUngroupedFace() -> Int {
//        let req: NSFetchRequest<NSNumber> = NSFetchRequest(entityName: "PhotoMetadata")
//        req.predicate = NSPredicate(format: "faceEmbedding != nil AND group == nil")
//        req.resultType = .countResultType
//        return (try? context.count(for: req)) ?? 0
//    }
//
//    func totalFaceEmbeddingCount() -> Int {
//        let req: NSFetchRequest<NSNumber> = NSFetchRequest(entityName: "PhotoMetadata")
//        req.predicate = NSPredicate(format: "faceEmbedding != nil")
//        req.resultType = .countResultType
//        return (try? context.count(for: req)) ?? 1
//    }
//
//    func countUngroupedScene() -> Int {
//        let req: NSFetchRequest<NSNumber> = NSFetchRequest(entityName: "PhotoMetadata")
//        req.predicate = NSPredicate(format: "sceneEmbedding != nil AND group == nil")
//        req.resultType = .countResultType
//        return (try? context.count(for: req)) ?? 0
//    }
//
//    func totalSceneEmbeddingCount() -> Int {
//        let req: NSFetchRequest<NSNumber> = NSFetchRequest(entityName: "PhotoMetadata")
//        req.predicate = NSPredicate(format: "sceneEmbedding != nil")
//        req.resultType = .countResultType
//        return (try? context.count(for: req)) ?? 1
//    }
//}
