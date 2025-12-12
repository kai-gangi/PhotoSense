import Foundation
import Photos
import CoreData

final class WarmupCoordinator: ObservableObject {
    @Published private(set) var isRunning = false

    @MainActor
    func start() async {
        guard !isRunning else { return }
        isRunning = true

        if PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined {
            await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }

        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized else {
            print("Photo permission denied")
            return
        }

        await PersistenceController.shared.loadStoresIfNeeded()

        // Import only metadata
        await PhotoImporter.shared.initialImportIfNeeded()
        await SimilarityAnalysisCoordinator.shared.startIfNeeded()

        // Now schedule blur jobs for all blurChecked == false
        await scheduleBlurJobs()

        isRunning = false
    }

    private func scheduleBlurJobs() async {
        let ctx = PersistenceController.shared.newBackgroundContext()

        let ids: [String] = await ctx.perform {
            let req = NSFetchRequest<NSDictionary>(entityName: "PhotoMetadata")
            req.predicate = NSPredicate(format: "blurChecked == NO")
            req.resultType = .dictionaryResultType

            let rows = (try? ctx.fetch(req)) ?? []
            return rows.compactMap { $0["id"] as? String }
        }

        await WorkScheduler.shared.enqueueMany(ids.map { .blur(assetID: $0) })
    }
}

