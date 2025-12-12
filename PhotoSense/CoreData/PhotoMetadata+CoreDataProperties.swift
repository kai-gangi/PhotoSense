//
//  PhotoMetadata+CoreDataProperties.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//
//

import Foundation
import CoreData
import Photos


extension PhotoMetadata {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<PhotoMetadata> {
        return NSFetchRequest<PhotoMetadata>(entityName: "PhotoMetadata")
    }

    @NSManaged public var date: Date?
    @NSManaged public var perceptualHash: String?
    @NSManaged public var duplicateHash: String?
    @NSManaged public var faceChecked: Bool
    @NSManaged public var faceEmbedding: Data?
    @NSManaged public var featuresUpdatedDate: Date?
    @NSManaged public var fileType: String?
    @NSManaged public var height: Int32
    @NSManaged public var id: String
    @NSManaged public var lastModified: Date?
    @NSManaged public var location: String?
    @NSManaged public var sceneEmbedding: Data?
    @NSManaged public var semanticLabels: String?
    @NSManaged public var tags: String?
    @NSManaged public var text: String?
    @NSManaged public var title: String?
    @NSManaged public var width: Int32
    @NSManaged public var isBlurry: Bool
    @NSManaged public var blurChecked: Bool

}

extension PhotoMetadata : Identifiable {

}

extension PhotoMetadata {
    var faceEmbeddingVector: [Float]? {
        guard let data = faceEmbedding else { return nil }
        return data.withUnsafeBytes {
            Array(UnsafeBufferPointer<Float>(start: $0.bindMemory(to: Float.self).baseAddress!,
                                             count: data.count / MemoryLayout<Float>.stride))
        }
    }

    func setFaceEmbedding(_ vector: [Float]) {
        var v = vector
        faceEmbedding = Data(bytes: &v, count: v.count * MemoryLayout<Float>.stride)
    }
    
    var sceneEmbeddingVector: [Float]? {
        guard let data = sceneEmbedding else { return nil }
        return data.withUnsafeBytes {
            Array(
                UnsafeBufferPointer<Float>(
                    start: $0.bindMemory(to: Float.self).baseAddress!,
                    count: data.count / MemoryLayout<Float>.stride
                )
            )
        }
    }

    func setSceneEmbedding(_ vector: [Float]) {
        var v = vector
        sceneEmbedding = Data(bytes: &v,
                              count: v.count * MemoryLayout<Float>.stride)
    }
}


extension PhotoMetadata {
    static func from(asset: PHAsset, in context: NSManagedObjectContext) -> PhotoMetadata {
        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", asset.localIdentifier)
        request.fetchLimit = 1

        if let existing = (try? context.fetch(request))?.first {
            return existing
        }

        let photo = PhotoMetadata(context: context)
        photo.id = asset.localIdentifier
        photo.date = asset.creationDate
        photo.width = Int32(asset.pixelWidth)
        photo.height = Int32(asset.pixelHeight)
        photo.faceChecked = false
        photo.lastModified = Date()
        // location, tags, etc. can be set later

        return photo
    }
}
