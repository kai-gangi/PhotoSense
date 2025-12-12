
import Foundation
import Photos
import CoreData

/// Coordinates app warmup tasks on launch.
@MainActor
final class WarmupCoordinator: ObservableObject {
    @Published private(set) var isRunning = false

    /// Starts the warmup process, including permissions, imports, and background jobs.
    func start() async {
        guard !isRunning else { return }
        isRunning = true

        if PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined {
            await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }

        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized else {
            print("Photo permission denied")
            isRunning = false
            return
        }

        await PersistenceController.shared.loadStoresIfNeeded()
        await PhotoImporter.shared.initialImportIfNeeded()
        await SimilarityAnalysisCoordinator.shared.startIfNeeded()
        await scheduleBlurJobs()
        await EmbeddingProgressManager.shared.startIfNeeded()
        isRunning = false
    }

    /// Schedules blur detection jobs for unchecked photos.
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

