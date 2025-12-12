import Foundation
import CoreData
import Photos
import UIKit

protocol CleanAnalysisCoordinatorProtocol {
    func startIfNeeded() async
}

actor CleanAnalysisCoordinator: CleanAnalysisCoordinatorProtocol {

    // MARK: - Singleton
    static let shared = CleanAnalysisCoordinator()

    // MARK: - State
    private var isStarted = false
    private let container = PersistenceController.shared.container

    /// The queue of photos requiring embedding/duplicate computation
    private let queue = PhotoEmbeddingQueue()

//    private let embeddingService: PhotoEmbeddingServiceProtocol = PhotoEmbeddingService()

    // MARK: - Start pipeline

    func startIfNeeded() async {
        guard !isStarted else { return }
        isStarted = true

        Task(priority: .utility) {
            await self.runPipeline()
        }
    }

    // MARK: - Full Pipeline

    private func runPipeline() async {
        // 1. Remove deleted assets from Core Data and memory indices
        await removeDeletedAssets()

        // 2. Ingest new or modified assets (metadata only)
        let changedAssets = fetchChangedAssets(since: IngestionState.lastScanDate)
        if !changedAssets.isEmpty {
            await ingestAssets(changedAssets)
        }
        IngestionState.lastScanDate = Date()

        // 3. Populate queue with photos missing embeddings OR newly created
        await populateQueue()

        // 4. Start ML + duplicate workers
        startWorkers(workerCount: 3)
    }

    // MARK: - Deleted Asset Cleanup

    private func removeDeletedAssets() async {
        let ctx = container.newBackgroundContext()
        ctx.undoManager = nil

        await ctx.perform {
            let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            let all = (try? ctx.fetch(request)) ?? []

            // FIXED: unwrap safely
            let coreDataIds = Set(all.compactMap { $0.id })

            let fetch = PHAsset.fetchAssets(withLocalIdentifiers: Array(coreDataIds), options: nil)
            var liveIds: Set<String> = []

            fetch.enumerateObjects { asset, _, _ in
                liveIds.insert(asset.localIdentifier)
            }

            let deleted = coreDataIds.subtracting(liveIds)

            for id in deleted {
                if let photo = all.first(where: { $0.id == id }) {
                    ctx.delete(photo)
                }

                // also remove from duplicate / similarity indexes
                Task { await SimilarityIndex.shared.remove(id: id) }
                Task { await SimilarityUnionFind.shared.remove(id) }
            }

            try? ctx.save()
        }

    }

    // MARK: - Changed Asset Discovery

    private func fetchChangedAssets(since date: Date) -> [PHAsset] {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "mediaType == %d AND (creationDate > %@ OR modificationDate > %@)",
            PHAssetMediaType.image.rawValue,
            date as NSDate,
            date as NSDate
        )

        let result = PHAsset.fetchAssets(with: options)
        var items: [PHAsset] = []
        items.reserveCapacity(result.count)

        result.enumerateObjects { asset, _, _ in
            items.append(asset)
        }

        return items
    }

    // MARK: - Ingestion

    private func ingestAssets(_ assets: [PHAsset]) async {
        let ctx = container.newBackgroundContext()
        ctx.undoManager = nil

        await ctx.perform {
            for asset in assets {
                autoreleasepool {
                    let photo = PhotoMetadata.from(asset: asset, in: ctx)

                    // Reset computed properties on re-ingest
                    photo.sceneEmbedding = nil
                    photo.faceEmbedding = nil
                    photo.faceChecked = false
                    photo.lastModified = Date()
                }
            }
            try? ctx.save()
        }
    }

    // MARK: - Populate Queue

    private func populateQueue() async {
        let ctx = container.newBackgroundContext()
        ctx.undoManager = nil

        await ctx.perform {
            let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            request.predicate = NSPredicate(format: "sceneEmbedding == nil OR faceChecked == NO")
            request.fetchBatchSize = 200

            let results = (try? ctx.fetch(request)) ?? []

            // FIX: unwrap optional IDs
            let ids = results.compactMap { $0.id }

            Task { await self.queue.enqueueMany(ids) }
        }
    }


    // MARK: - Worker Pool

    private func startWorkers(workerCount: Int) {
        guard workerCount > 0 else { return }

        for _ in 0..<workerCount {
            Task.detached(priority: .utility) { [container] in

                let ctx = container.newBackgroundContext()
                ctx.undoManager = nil

                while let id = await self.queue.dequeue() {

                    if Task.isCancelled { return }

//                    // 1. Embedding computation (blocking)
//                    ctx.performAndWait {
//                        Self.processPhoto(id: id, in: ctx, embeddingService: embeddingService)
//                    }

                    // 2. Duplicate hashing worker (async)
                    Task.detached(priority: .utility) {
                        let simCtx = container.newBackgroundContext()
                        simCtx.undoManager = nil
                        await SimilarityWorker.process(id: id, context: simCtx)
                    }
                    
                    Task.detached(priority: .utility) {
                        let dupCtx = container.newBackgroundContext()
                        dupCtx.undoManager = nil
                        await DuplicateWorker.process(id: id, context: dupCtx)
                    }
                    

                    // Light throttling
                    try? await Task.sleep(nanoseconds: 10_000_000) // 10ms
                }
            }
        }
    }

    // MARK: - Per Photo Processing (Embeddings Only)

    private static func processPhoto(
        id: String,
        in context: NSManagedObjectContext
//        embeddingService: PhotoEmbeddingServiceProtocol
    ) {
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", id)
        req.fetchLimit = 1

        guard let photo = (try? context.fetch(req))?.first else { return }

        let fetched = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
        guard let asset = fetched.firstObject else { return }

//        let result = embeddingService.computeEmbeddings(for: asset)

//        if let vec = result.faceEmbedding {
//            photo.setFaceEmbedding(vec)
//            photo.faceChecked = true
//        } else {
//            photo.faceChecked = true
//        }

//        if let scene = result.sceneEmbedding {
//            photo.setSceneEmbedding(scene)
//        }

        photo.lastModified = Date()

        try? context.save()
    }
}
