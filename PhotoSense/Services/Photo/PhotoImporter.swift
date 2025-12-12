import Foundation
import Photos
import CoreData
import os.log

final class PhotoImporter: NSObject, PHPhotoLibraryChangeObserver {

    static let shared = PhotoImporter()
    private let logger = Logger(subsystem: "com.photosense", category: "importer")

    private var cachedFetch: PHFetchResult<PHAsset>?
    private let firstImportKey = "first_import_done"

    private override init() {
        super.init()

        PHPhotoLibrary.shared().register(self)

        let opts = PHFetchOptions()
        opts.includeHiddenAssets = false

        if UserDefaults.standard.bool(forKey: firstImportKey) {
            let last = UserDefaults.standard.object(forKey: "lastImport") as? Date ?? .distantPast
            opts.predicate = NSPredicate(format: "creationDate > %@", last as NSDate)
        }

        cachedFetch = PHAsset.fetchAssets(with: .image, options: opts)
    }

    deinit { PHPhotoLibrary.shared().unregisterChangeObserver(self) }

    // ---------------------------------------------------------
    // MARK: INITIAL IMPORT (NO BLUR DETECTION ANYMORE)
    // ---------------------------------------------------------
    func initialImportIfNeeded() async {
        guard let fetch = cachedFetch else { return }

        let ctx = PersistenceController.shared.newBackgroundContext()
        ctx.undoManager = nil

        await ctx.perform {
            let existing = self.fetchExistingIDs(in: ctx)
            var inserted = 0

            fetch.enumerateObjects { asset, _, _ in
                if !existing.contains(asset.localIdentifier) {
                    let p = PhotoMetadata(context: ctx)
                    p.id = asset.localIdentifier
                    p.date = asset.creationDate
                    p.width = Int32(asset.pixelWidth)
                    p.height = Int32(asset.pixelHeight)
                    p.fileType = asset.mediaSubtypes.contains(.photoScreenshot) ? "screenshot" : "camera"
                    p.blurChecked = false
                    p.isBlurry = false
                    p.faceChecked = false
                    p.sceneEmbedding = nil

                    inserted += 1
                }
            }

            try? ctx.save()
            self.logger.info("Initial import: \(inserted) photos")
        }

        UserDefaults.standard.set(true, forKey: firstImportKey)
        UserDefaults.standard.set(Date(), forKey: "lastImport")
    }

    // ---------------------------------------------------------
    // MARK: LIBRARY CHANGES
    // ---------------------------------------------------------
    func photoLibraryDidChange(_ change: PHChange) {
        guard let fetch = cachedFetch,
              let details = change.changeDetails(for: fetch) else { return }

        cachedFetch = details.fetchResultAfterChanges

        let added = details.insertedObjects
        let removed = details.removedObjects

        Task.detached(priority: .utility) {
            await self.handleChanges(added: added, removed: removed)
        }
    }

    private func handleChanges(added: [PHAsset], removed: [PHAsset]) async {
        let ctx = PersistenceController.shared.newBackgroundContext()

        await ctx.perform {
            for asset in added {
                let p = PhotoMetadata(context: ctx)
                p.id = asset.localIdentifier
                p.date = asset.creationDate
                p.width = Int32(asset.pixelWidth)
                p.height = Int32(asset.pixelHeight)
                p.fileType = asset.mediaSubtypes.contains(.photoScreenshot) ? "screenshot" : "camera"
            }

            for asset in removed {
                self.delete(id: asset.localIdentifier, in: ctx)
            }

            try? ctx.save()
        }

        // Newly added → send to background work queues
        for asset in added {
            await WorkScheduler.shared.enqueue(.blur(assetID: asset.localIdentifier))
        }
    }

    // ---------------------------------------------------------
    // MARK: HELPERS
    // ---------------------------------------------------------
    private func fetchExistingIDs(in ctx: NSManagedObjectContext) -> Set<String> {
        let req = NSFetchRequest<NSDictionary>(entityName: "PhotoMetadata")
        req.propertiesToFetch = ["id"]
        req.resultType = .dictionaryResultType

        let rows = (try? ctx.fetch(req)) ?? []
        return Set(rows.compactMap { $0["id"] as? String })
    }

    private func delete(id: String, in ctx: NSManagedObjectContext) {
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.fetchLimit = 1
        req.predicate = NSPredicate(format: "id == %@", id)
        if let obj = try? ctx.fetch(req).first {
            ctx.delete(obj)
        }
    }
}
