import UIKit
import Photos
import CoreData

enum BlurWorker {

    static func process(id: String, context: NSManagedObjectContext) async {

        let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
        guard let asset else { return }

        guard let thumbnail = await BlurDetectionService.loadSmallThumbnail(asset: asset) else { return }

        // 🚫 Prevent GPU work while app is backgrounded
        let appState = await MainActor.run { UIApplication.shared.applicationState }
        guard appState == .active else {
            print("Skipping blur for \(id) — app is backgrounded")
            return
        }

        // GPU-safe call
        let score = BlurDetectionService.shared?.blurScore(for: thumbnail) ?? 0
        let blurry = score < 0.08
        print("score:", score, " asset:", asset.localIdentifier)

        await context.perform {
            let req = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1

            guard let p = (try? context.fetch(req))?.first else { return }

            p.blurChecked = true
            p.isBlurry = blurry

            if blurry {
                CleanCounters.increment(.blurry)
            }

            try? context.save()
        }

        await MainActor.run {
            WorkNotificationCenter.shared.notify()
        }
    }
}

