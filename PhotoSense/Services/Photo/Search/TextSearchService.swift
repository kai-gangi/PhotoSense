//
//  TextSearchService.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//

import Foundation
import CoreData

/// Searches photos by OCR-extracted text.
final class TextSearchService {
    static let shared = TextSearchService()
    private init() {}
    /// Searches photos containing the given text (case-insensitive).
    func search(query: String, limit: Int = 50) async -> [PhotoMetadata] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        let context = PersistenceController.shared.container.viewContext
        return await context.perform {
            let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            request.predicate = NSPredicate(
                format: "text CONTAINS[cd] %@",
                query
            )
            request.fetchLimit = limit
            request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
            return (try? context.fetch(request)) ?? []
        }
    }
}
