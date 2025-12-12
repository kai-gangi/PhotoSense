import UIKit
import Photos
import CoreData

/// Handles similarity processing and duplicate detection for photos.
enum SimilarityWorker {
    /// Maximum Hamming distance to consider "near duplicate".
    private static let maxDistance = 3
    /// Processes similarity and duplicate detection for a photo.
    static func process(id: String, context: NSManagedObjectContext) async {
        let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
        guard let asset else { return }
        guard let thumbnail = await BlurDetectionService.loadSmallThumbnail(asset: asset) else {
            return
        }
        guard await UIApplication.shared.applicationState == .active else {
            return
        }
        guard let hash = SimilarityHasher.hash(for: thumbnail) else { return }
        let nearDupIds = await SimilarityIndex.shared.nearDuplicates(
            ofHash: hash,
            for: id,
            maxDistance: maxDistance
        )
        await SimilarityIndex.shared.setHash(hash, for: id)
        for otherId in nearDupIds {
            await SimilarityUnionFind.shared.union(id, otherId)
        }
        await context.perform {
            let req = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1
            guard let photo = (try? context.fetch(req))?.first else { return }
            photo.perceptualHash = SimilarityHasher.hexString(from: hash)
            photo.lastModified = Date()
            try? context.save()
        }
    }
}
        // 6. Notify UI that work happened
        await MainActor.run {
            WorkNotificationCenter.shared.notify()
        }
    }
}
