import Foundation
import CoreData
import Photos

struct CleanStats {
    var counts: [CleanCategory: Int]
    var sizeBytes: [CleanCategory: Int64]
    var loading: [CleanCategory: Bool]
}

extension CleanStats {
    static var empty: CleanStats {
        CleanStats(
            counts: Dictionary(uniqueKeysWithValues: CleanCategory.allCases.map { ($0, 0) }),
            sizeBytes: Dictionary(uniqueKeysWithValues: CleanCategory.allCases.map { ($0, 0) }),
            loading: Dictionary(uniqueKeysWithValues: CleanCategory.allCases.map { ($0, false) })
        )
    }
}


protocol CleanStatsServiceProtocol {
    func fetchStats() async -> CleanStats
}


final class CleanStatsService: CleanStatsServiceProtocol {
    
    static let shared = CleanStatsService()
    private let container = PersistenceController.shared.container
    private init() {}
        
    func fetchStats() async -> CleanStats {
        let context = container.newBackgroundContext()
        context.undoManager = nil
        
        return await context.perform { [self] in
            var stats = CleanStats.empty
            
            let screenshots = fetchPhotos(
                where: NSPredicate(format: "fileType == %@", "screenshot"),
                in: context
            )
            stats.counts[.screenshots] = screenshots.count
            stats.sizeBytes[.screenshots] = totalSize(for: screenshots)
       
            let blurry = fetchPhotos(
                where: NSPredicate(format: "isBlurry == YES"),
                in: context
            )
            stats.counts[.blurry] = blurry.count
            stats.sizeBytes[.blurry] = totalSize(for: blurry)
               
            let duplicates = computeDuplicateStats(context: context)
            stats.counts[.duplicates] = duplicates.count
            stats.sizeBytes[.duplicates] = duplicates.bytes
            
            let similar = computeSimilarStats(context: context)
            stats.counts[.similar] = similar.count
            stats.sizeBytes[.similar] = similar.bytes
            
            return stats
        }
    }
        
    private func fetchPhotos(
        where predicate: NSPredicate,
        in context: NSManagedObjectContext
    ) -> [PhotoMetadata] {
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = predicate
        return (try? context.fetch(req)) ?? []
    }
        
    private func estimatedBytes(for p: PhotoMetadata) -> Int64 {
        // Simple fallback model until you store real file sizes
        let pixels = Int64(p.width) * Int64(p.height)
        return max(pixels / 4, 60_000) // minimum ~60KB
    }
    
    private func totalSize(for list: [PhotoMetadata]) -> Int64 {
        list.reduce(0) { $0 + estimatedBytes(for: $1) }
    }
    
    private func computeDuplicateStats(context: NSManagedObjectContext) -> (count: Int, bytes: Int64) {
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "duplicateHash != nil")

        let photos = (try? context.fetch(req)) ?? []

        let grouped = Dictionary(grouping: photos) { $0.duplicateHash ?? "" }

        var dupCount = 0
        var totalBytes: Int64 = 0

        for group in grouped.values {
            guard group.count > 1 else { continue }
            dupCount += group.count
            totalBytes += totalSize(for: group)
        }

        return (dupCount, totalBytes)
    }

    private func computeSimilarStats(context: NSManagedObjectContext) -> (count: Int, bytes: Int64) {
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "date != nil")
        req.sortDescriptors = [NSSortDescriptor(keyPath: \PhotoMetadata.date, ascending: true)]
        
        let photos = (try? context.fetch(req)) ?? []
        guard photos.count > 1 else { return (0, 0) }
        
        // Group photos taken within 5 seconds of each other
        let maxTimeGap: TimeInterval = 5.0
        
        var simCount = 0
        var totalBytes: Int64 = 0
        
        var currentGroup: [PhotoMetadata] = []
        var lastDate: Date?
        
        for photo in photos {
            guard let photoDate = photo.date else { continue }
            
            if let last = lastDate {
                let gap = photoDate.timeIntervalSince(last)
                if gap <= maxTimeGap {
                    currentGroup.append(photo)
                } else {
                    // New group - process previous
                    if currentGroup.count > 1 {
                        simCount += currentGroup.count
                        totalBytes += totalSize(for: currentGroup)
                    }
                    currentGroup = [photo]
                }
            } else {
                currentGroup = [photo]
            }
            lastDate = photoDate
        }
        
        // Don't forget the last group
        if currentGroup.count > 1 {
            simCount += currentGroup.count
            totalBytes += totalSize(for: currentGroup)
        }
        
        return (simCount, totalBytes)
    }
}
