import CoreData
import Photos
import UIKit

/// Handles embedding processing for photos (scene, face, OCR).
enum EmbeddingWorker {
    /// Processes scene embedding for a photo.
    static func processScene(id: String, context: NSManagedObjectContext) async {
        guard let _ = await fetchPhoto(id: id, context: context),
              let image = await loadThumbnail(id: id) else { return }
        let labels = await SceneEmbeddingService.shared.classify(image)
        let labelsString = labels?.joined(separator: ",")
        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1
            guard let photo = (try? context.fetch(req))?.first else { return }
            if let ls = labelsString {
                photo.semanticLabels = ls
                try? context.save()
            }
        }
    }
    /// Processes face embedding for a photo.
    static func processFace(id: String, context: NSManagedObjectContext) async {
        guard let _ = await fetchPhoto(id: id, context: context),
              let image = await loadFaceImage(id: id) else { return }
        let embedding = await FaceEmbeddingService.shared?.extractFaceEmbedding(from: image)
        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1
            guard let photo = (try? context.fetch(req))?.first else { return }
            if let emb = embedding {
                photo.setFaceEmbedding(emb)
            }
            photo.faceChecked = true
            try? context.save()
        }
    }
    /// Processes OCR text extraction for a photo.
    static func processOCR(id: String, context: NSManagedObjectContext) async {
        guard let _ = await fetchPhoto(id: id, context: context),
              let image = await loadThumbnail(id: id) else { return }
        let text = await OCRService.shared.extractText(from: image)
        
        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1
            guard let photo = (try? context.fetch(req))?.first else { return }
            
            if let t = text, !t.isEmpty {
                photo.text = t
                try? context.save()
            }
        }
    }
    
    /// Full analysis: all embeddings + OCR + hashing for a photo
    static func processFullAnalysis(id: String, context: NSManagedObjectContext) async {
        // Fetch photo ID for re-fetching inside perform blocks
        guard let _ = await fetchPhoto(id: id, context: context) else { return }
        
        // Load larger image for face detection
        let faceImage = await loadFaceImage(id: id)
        
        // Load smaller thumbnail for scene/OCR (faster)
        let thumbnail = await loadThumbnail(id: id)
        
        // Face embedding - use larger image
        var faceEmbedding: [Float]? = nil
        if let img = faceImage {
            faceEmbedding = await FaceEmbeddingService.shared?.extractFaceEmbedding(from: img)
            if faceEmbedding != nil {
                print("✅ Found face in \(id)")
            }
        }
        
        // Scene labels - can use thumbnail
        var labelsString: String? = nil
        if let img = thumbnail {
            let sceneLabels = await SceneEmbeddingService.shared.classify(img)
            labelsString = sceneLabels?.joined(separator: ",")
            if let sceneLabels = sceneLabels, !sceneLabels.isEmpty {
                print("🖼️ Scene labels for photo \(id): \(sceneLabels.joined(separator: ", "))")
            } else {
                print("🖼️ No scene labels for photo \(id)")
            }
        }
        
        // OCR - can use thumbnail
        var ocrText: String? = nil
        if let img = thumbnail {
            ocrText = await OCRService.shared.extractText(from: img)
        }
        
        // Apply all changes in a single perform block
        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1
            guard let photo = (try? context.fetch(req))?.first else { return }
            
            if photo.faceEmbedding == nil {
                if let embedding = faceEmbedding {
                    photo.setFaceEmbedding(embedding)
                    print("✅ Stored face embedding for \(id)")
                }
                photo.faceChecked = true
            }
            
            if photo.semanticLabels == nil, let labels = labelsString {
                photo.semanticLabels = labels
            }
            
            if photo.text == nil, let text = ocrText, !text.isEmpty {
                photo.text = text
            }
            
            try? context.save()
        }
        
        // Compute duplicate hash (SHA-256 for exact duplicates)
        await DuplicateWorker.process(id: id, context: context)
        
        // Compute perceptual hash (for visual similarity)
        await SimilarityWorker.process(id: id, context: context)
        
        // Notify UI
        await MainActor.run {
            WorkNotificationCenter.shared.notify()
        }
    }
    
    // MARK: - Helpers
    
    private static func fetchPhoto(id: String, context: NSManagedObjectContext) async -> PhotoMetadata? {
        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id)
            req.fetchLimit = 1
            return (try? context.fetch(req))?.first
        }
    }
    
    private static func loadThumbnail(id: String) async -> UIImage? {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject else {
            return nil
        }
        return await BlurDetectionService.loadSmallThumbnail(asset: asset)
    }
    
    /// Load a larger image for face detection/embedding (at least 512x512)
    private static func loadFaceImage(id: String) async -> UIImage? {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject else {
            return nil
        }
        
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .highQualityFormat
        opts.resizeMode = .fast
        opts.isSynchronous = false
        opts.isNetworkAccessAllowed = true
        
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 800, height: 800), // Larger for face detection
                contentMode: .aspectFit,
                options: opts
            ) { img, info in
                // Only resume if not degraded or if it's the final image
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if !isDegraded {
                    continuation.resume(returning: img)
                }
            }
        }
    }
}
