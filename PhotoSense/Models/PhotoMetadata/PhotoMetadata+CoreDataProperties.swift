//
//  PhotoMetadata+CoreDataProperties.swift
//  PhotoSense
//
//  Purpose:
//  Defines Core Data managed properties and fetch helpers for PhotoMetadata.
//
//  Responsibilities:
//  - Expose typed @NSManaged fields matching the data model
//  - Provide a convenience fetchRequest()
//  - Offer lightweight computed convenience around placeholder fields (e.g. tags)
//
//  Notes:
//  - `tags` is currently an NSObject? placeholder; when migrating to a proper
//    tag model (e.g. [String] Transformable or related entity), replace the
//    storage + helper below.
//  - `date` stored as String (ISO-ish). Consider moving to Date for richer querying.
//

import Foundation
import CoreData

// MARK: - Generated Properties
extension PhotoMetadata {

    /// Convenience typed fetch request.
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PhotoMetadata> {
        NSFetchRequest<PhotoMetadata>(entityName: "PhotoMetadata")
    }

    /// PHAsset localIdentifier (primary key reference).
    @NSManaged public var id: String?
    /// Placeholder tag storage (currently generic). See `tagsString`.
    @NSManaged public var tags: NSObject?
    /// Creation date string (ISO format chosen during import) or nil.
    @NSManaged public var date: String?
    /// "lat,lon" coordinate string if available.
    @NSManaged public var location: String?
    /// File/media type descriptor (e.g. "image").
    @NSManaged public var fileType: String?
    /// Optional title (reserved for future annotation).
    @NSManaged public var title: String?
    /// Optional freeform text / caption.
    @NSManaged public var text: String?
}

// MARK: - Convenience
extension PhotoMetadata {
    /// Treat the placeholder `tags` field as a single String (if applicable).
    var tagsString: String? {
        tags as? String
    }
}

// MARK: - Identifiable
extension PhotoMetadata: Identifiable { }
