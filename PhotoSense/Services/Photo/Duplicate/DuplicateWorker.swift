import Foundation
import CoreData
import Photos
import UIKit

enum DuplicateWorker {

    static func process(id: String, context: NSManagedObjectContext) async {
        // 1. Resolve PHAsset
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
        guard let asset = fetch.firstObject else {
            return
        }

        // 2. Load original file data
        guard let data = await DuplicateHasher.loadFileData(for: asset) else {
            return
        }

        // 3. Compute SHA-256 hash
        let hash = DuplicateHasher.sha256Hex(for: data)

        // 4. Write to Core Data
        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1

            guard let photo = (try? context.fetch(req))?.first else { return }

            // Avoid re-hashing if unchanged
            if photo.duplicateHash != hash {
                photo.duplicateHash = hash
                photo.lastModified = Date()
            }

            try? context.save()
        }

        // 5. Let UI know something changed (so stats can refresh)
        await MainActor.run {
            WorkNotificationCenter.shared.notify()
        }
    }
}
