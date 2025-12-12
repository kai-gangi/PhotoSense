import Foundation
import CoreData

final class PersistenceController: @unchecked Sendable {
    static let shared = PersistenceController()
    
    let container: NSPersistentContainer
    private var storesLoaded = false

    private init() {
        container = NSPersistentContainer(name: "PhotoMetadata")
    }

    @MainActor
    func loadStoresIfNeeded() async {
        guard storesLoaded == false else { return }

        await withCheckedContinuation { continuation in
            container.loadPersistentStores { _, error in
                if let error { fatalError("Core Data error: \(error)") }

                self.container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
                self.container.viewContext.automaticallyMergesChangesFromParent = true
                self.storesLoaded = true
                
                continuation.resume()
            }
        }
    }
    
    private func delete(_ items: [PhotoMetadata]) {
        let context = PersistenceController.shared.container.viewContext
            
        for item in items {
            context.delete(item)
        }
        try? context.save()
    }


    nonisolated func newBackgroundContext() -> NSManagedObjectContext {
        let ctx = container.newBackgroundContext()
        ctx.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        ctx.automaticallyMergesChangesFromParent = false
        ctx.undoManager = nil
        return ctx
    }
}

struct IngestionState {
    static var lastScanDate: Date {
        get { UserDefaults.standard.object(forKey: "lastIngestedDate") as? Date ?? .distantPast }
        set { UserDefaults.standard.set(newValue, forKey: "lastIngestedDate") }
    }
}
