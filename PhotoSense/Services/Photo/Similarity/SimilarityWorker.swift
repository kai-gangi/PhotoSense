import UIKit
import Photos
import CoreData

enum SimilarityWorker {

    /// Maximum Hamming distance to consider "near duplicate".
    private static let maxDistance = 5

    static func process(id: String, context: NSManagedObjectContext) async {
        // 1. Get PHAsset
        let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
        guard let asset else { return }

        // 2. Load a reasonably sized thumbnail
        guard let thumbnail = await BlurDetectionService.loadSmallThumbnail(asset: asset) else {
            return
        }

        // Optional: avoid GPU work when app is backgrounded (same trick as blur)
        guard await UIApplication.shared.applicationState == .active else {
            print("Skipping duplicate hash for \(id) — app is backgrounded")
            return
        }

        // 3. Compute perceptual hash
        guard let hash = SimilarityHasher.hash(for: thumbnail) else { return }

        // 4. Update in-memory index & union-find
        //    (build clusters incrementally)
        let nearDupIds = await SimilarityIndex.shared.nearDuplicates(
            ofHash: hash,
            for: id,
            maxDistance: maxDistance
        )

        await SimilarityIndex.shared.setHash(hash, for: id)

        for otherId in nearDupIds {
            await SimilarityUnionFind.shared.union(id, otherId)
        }

        // 5. Persist hash string in Core Data
        await context.perform {
            let req = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1

            guard let photo = (try? context.fetch(req))?.first else { return }

            photo.perceptualHash = SimilarityHasher.hexString(from: hash)
            photo.lastModified = Date()

            // No CleanCounters increment here.
            // We'll compute counts from DSU clusters for the UI.
            try? context.save()
        }

        // 6. Notify UI that work happened
        await MainActor.run {
            WorkNotificationCenter.shared.notify()
        }
    }
}
