//
//  Persistence.swift
//  PhotoSense
//
//  Purpose:
//  Central Core Data stack wrapper for the app (lightweight façade).
//
//  Responsibilities:
//  - Own and initialize NSPersistentContainer
//  - Expose main view context
//  - Provide convenience background context utilities
//  - Offer focused fetch helpers (e.g. fetchPhotos)
//  - Supply a small generic fetch API for future expansion
//
//  Configuration:
//  - Assumes model name "PhotoMetadata" (adjust if model renamed)
//  - Uses default store locations
//
//  Threading:
//  - `context` is main queue (UI usage)
//  - `newBackgroundContext()` and `performBackground(_:)` supply private queue contexts
//
//  Notes:
//  - The `tags` field in PhotoMetadata is currently an NSObject? placeholder. The
//    predicate in fetchPhotos for tags may need adjusting once a real tag model
//    (e.g. Transformable [String] or related entity) is implemented.
//  - Error handling kept minimal (prints); escalate as needed.
//

import CoreData
import Foundation

struct PersistenceController {
    // MARK: - Singleton
    static let shared = PersistenceController()
    
    // MARK: - Core Data Stack
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "PhotoMetadata")
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                // Fail fast — adjust to non-fatal if recovery desired
                fatalError("Core Data store load failed: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    // MARK: - Main Context
    var context: NSManagedObjectContext {
        container.viewContext
    }
    
    // MARK: - Background Context Helpers
    func newBackgroundContext() -> NSManagedObjectContext {
        let ctx = container.newBackgroundContext()
        ctx.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return ctx
    }
    
    func performBackground(_ work: @escaping (NSManagedObjectContext) -> Void) {
        let ctx = newBackgroundContext()
        ctx.perform {
            work(ctx)
        }
    }
    
    // MARK: - Save Utility
    @discardableResult
    func save(context ctx: NSManagedObjectContext? = nil) -> Bool {
        let ctx = ctx ?? context
        guard ctx.hasChanges else { return true }
        do {
            try ctx.save()
            return true
        } catch {
            print("⚠️ Core Data save error: \(error)")
            return false
        }
    }
    
    // MARK: - Generic Fetch
    func fetch<T: NSManagedObject>(_ request: NSFetchRequest<T>, context ctx: NSManagedObjectContext? = nil) -> [T] {
        let ctx = ctx ?? context
        do { return try ctx.fetch(request) } catch {
            print("⚠️ Fetch error (\(T.self)): \(error)")
            return []
        }
    }
    
    // MARK: - Photo-Specific Fetch
    /// Fetch photos filtered by optional tags (ANY IN semantics — placeholder), year (derived from `date`), and exact location string.
    func fetchPhotos(tags: [String]? = nil, date: Date? = nil, location: String? = nil) -> [PhotoMetadata] {
        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        var predicates: [NSPredicate] = []
        
        if let tags = tags, !tags.isEmpty {
            // NOTE: Placeholder: actual tag storage is currently a single NSObject?; adjust when tag model finalized.
            predicates.append(NSPredicate(format: "ANY tags IN %@", tags))
        }
        
        if let date = date {
            let calendar = Calendar.current
            let year = calendar.component(.year, from: date)
            guard
                let startOfYear = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
                let startNextYear = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1))
            else { return [] }
            // Stored `date` is a String; for accurate querying this would ideally be a Date attribute
            predicates.append(NSPredicate(format: "date >= %@ AND date < %@", startOfYear as NSDate, startNextYear as NSDate))
        }
        
        if let location = location {
            predicates.append(NSPredicate(format: "location == %@", location))
        }
        
        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        }
        
        return fetch(request)
    }
}
