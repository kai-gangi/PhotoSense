//
//  Persistence.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/14/25.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init() {
    container = NSPersistentContainer(name: "PhotoMetadata")
        container.loadPersistentStores { storeDescription, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
    }
    
    var context: NSManagedObjectContext {
        return container.viewContext
    }
        /// Fetch photos matching given characteristics. Pass nil to ignore a characteristic.
        func fetchPhotos(tags: [String]? = nil, date: Date? = nil, location: String? = nil) -> [PhotoMetadata] {
            let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            var predicates: [NSPredicate] = []

            if let tags = tags, !tags.isEmpty {
                // Assuming tags is stored as [String] in the model (update if needed)
                predicates.append(NSPredicate(format: "ANY tags IN %@", tags))
            }
            if let date = date {
                // If only year is provided, filter by year
                let calendar = Calendar.current
                let year = calendar.component(.year, from: date)
                let startOfYear = calendar.date(from: DateComponents(year: year, month: 1, day: 1))!
                let endOfYear = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1))!
                predicates.append(NSPredicate(format: "date >= %@ AND date < %@", startOfYear as NSDate, endOfYear as NSDate))
            }
            if let location = location {
                predicates.append(NSPredicate(format: "location == %@", location))
            }
            if !predicates.isEmpty {
                request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
            }
            do {
                return try context.fetch(request)
            } catch {
                print("Fetch error: \(error)")
                return []
            }
        }
}
