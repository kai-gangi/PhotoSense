////
////  Untitled.swift
////  PhotoSense
////
////  Created by Kai Gangi on 9/14/25.
////
//
//import Photos
//import CoreData
//import CoreLocation
//
//func savePhotoMetadata(asset: PHAsset, tags: String, text: String?) {
//    let context = PersistenceController.shared.context
//    
//    // Check if already exists
//    let fetchRequest: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//    fetchRequest.predicate = NSPredicate(format: "id == %@", asset.localIdentifier)
//    
//    if let results = try? context.fetch(fetchRequest), results.first != nil {
//        return // already saved
//    }
//    
//    let metadata = PhotoMetadata(context: context)
//    metadata.id = asset.localIdentifier
//    metadata.date = asset.creationDate
//    if let loc = asset.location {
//        metadata.location = loc
//    }
//    metadata.fileType = asset.mediaType == .image ? "photo" : "video"
//    metadata.tags = tags
//    metadata.text = text
//    
//    do {
//        try context.save()
//    } catch {
//        print("Failed to save photo metadata: \(error)")
//    }
//}
