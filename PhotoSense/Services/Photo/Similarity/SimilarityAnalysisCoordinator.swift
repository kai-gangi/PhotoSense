import Foundation
import CoreData

final class SimilarityAnalysisCoordinator {

    static let shared = SimilarityAnalysisCoordinator()

    private var isRunning = false

    private init() {}

    @MainActor
    func startIfNeeded() async {
        guard !isRunning else { return }
        isRunning = true

        Task(priority: .utility) {
            await self.runLoop()
        }
    }

    private func runLoop() async {
        let ctx = PersistenceController.shared.newBackgroundContext()
        ctx.undoManager = nil

        while true {
            let batch = await fetchNextBatch(context: ctx)
            if batch.isEmpty { break }

            for id in batch {
                await SimilarityWorker.process(id: id, context: ctx)
            }

            await ctx.perform { try? ctx.save(); ctx.reset() }
        }

        await MainActor.run { self.isRunning = false }
    }

    private func fetchNextBatch(context: NSManagedObjectContext) async -> [String] {
        await context.perform {
            let req = NSFetchRequest<NSManagedObjectID>(entityName: "PhotoMetadata")
            req.resultType = .managedObjectIDResultType
            req.fetchLimit = 200
            req.predicate = NSPredicate(format: "perceptualHash == nil")

            let ids = (try? context.fetch(req)) ?? []
            return ids.compactMap { id in
                (try? context.existingObject(with: id) as? PhotoMetadata)?.id
            }
        }
    }
}
