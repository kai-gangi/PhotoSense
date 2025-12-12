//import Foundation
//import CoreData
//import Photos
//import Vision
//import UIKit
//import os.log
//
//enum MobileFaceNetLoader {
//    static func load() async throws -> VNCoreMLModel {
//        return try await Task.detached(priority: .high) {
//            let core = try MobileFaceNet(configuration: .init()).model
//            return try VNCoreMLModel(for: core)
//        }.value
//    }
//}
//
//final class EmbeddingWarmup {
//    private let imageManager = PHImageManager.default()
//    private let logger = Logger(
//            subsystem: "com.photosense",
//            category: "EmbeddingWarmup"
//        )
//    private var faceEmbedder: MobileFaceNetEmbedder?
//    private let sceneGenerator = VNGenerateImageFeaturePrintRequest()
//    
//    // MARK: - Load model (background safe)
//
//    func loadModel() async {
//        do {
//            let vnModel = try await MobileFaceNetLoader.load()
//            faceEmbedder = MobileFaceNetEmbedder(model: vnModel)
//        } catch {
//        }
//    }
//    
//
//    // MARK: - Run warmup (no progress)
//
//    func run() async {
//        let context = PersistenceController.shared.newBackgroundContext()
//
//        // 1. Fetch IDs inside CD queue (no self used!)
//        let ids: [String] = await context.perform {
//            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//            req.predicate = NSPredicate(format: "faceChecked == NO")
//            let items = (try? context.fetch(req)) ?? []
//            return items.map { $0.id }
//        }
//
//        if ids.isEmpty {
//            logger.info("No embeddings needed.")
//            return
//        }
//
//        logger.info("Embedding warmup for \(ids.count) photos")
//
//        // 2. Process embedding OUTSIDE Core Data
//        for id in ids {
//            let result = processSinglePhoto(id: id)
//
//            // 3. Write results INSIDE Core Data (no self!)
//            await context.perform {
//                let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//                req.predicate = NSPredicate(format: "id == %@", id)
//                req.fetchLimit = 1
//
//                guard let meta = try? context.fetch(req).first else { return }
//
//                if let f = result.faceVec { meta.setFaceEmbedding(f) }
//                if let s = result.sceneVec { meta.setSceneEmbedding(s) }
//
//                meta.faceChecked = true
//                meta.lastModified = Date()
//            }
//        }
//
//        // 4. Save once
//        await context.perform {
//            try? context.save()
//        }
//
//        logger.info("Embedding warmup complete")
//    }
//
//    // MARK: - FACE DETECTION
//
//    private func detectFaceCrop(from cgImage: CGImage) -> CGImage? {
//        let request = VNDetectFaceRectanglesRequest()
//        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
//
//        do { try handler.perform([request]) }
//        catch { return nil }
//
//        guard let face = request.results?.first else { return nil }
//
//        let w = CGFloat(cgImage.width)
//        let h = CGFloat(cgImage.height)
//        let bb = face.boundingBox
//
//        let rect = CGRect(
//            x: bb.origin.x * w,
//            y: (1 - bb.origin.y - bb.height) * h,
//            width: bb.width * w,
//            height: bb.height * h
//        ).integral
//
//        return cgImage.cropping(to: rect)
//    }
//    
//    private func fetchMeta(id: String, context: NSManagedObjectContext) -> PhotoMetadata? {
//         let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//         req.predicate = NSPredicate(format: "id == %@", id)
//         req.fetchLimit = 1
//         return try? context.fetch(req).first
//     }
//
//    // MARK: - SCENE embedding
//
//    private func computeSceneEmbedding(from cgImage: CGImage) -> [Float]? {
//        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
//
//        do {
//            try handler.perform([sceneGenerator])
//        } catch {
//            logger.error("Scene embedding error: \(error.localizedDescription)")
//            return nil
//        }
//
//        guard let obs = sceneGenerator.results?.first as? VNFeaturePrintObservation else {
//            return nil
//        }
//
//        let data = obs.data
//        let count = data.count / MemoryLayout<Float>.stride
//
//        return data.withUnsafeBytes { buffer -> [Float]? in
//            guard let base = buffer.bindMemory(to: Float.self).baseAddress else { return nil }
//            return Array(UnsafeBufferPointer(start: base, count: count))
//        }
//    }
//    private func processSinglePhoto(id: String) -> (faceVec: [Float]?, sceneVec: [Float]?) {
//        let imageManager = PHImageManager.default()
//
//        // Fetch asset
//        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
//        guard let asset = fetch.firstObject else { return (nil, nil) }
//
//        // Image data
//        var data: Data?
//        let opts = PHImageRequestOptions()
//        opts.isSynchronous = true
//
//        imageManager.requestImageDataAndOrientation(for: asset, options: opts) {
//            d, _, _, _ in data = d
//        }
//
//        guard
//            let d = data,
//            let ui = UIImage(data: d),
//            let cg = ui.cgImage
//        else { return (nil, nil) }
//
//        // Face embedding
//        var faceVec: [Float]? = nil
//        if let faceCG = detectFaceCrop(from: cg),
//           let vec = faceEmbedder?.computeEmbedding(from: faceCG)
//        {
//            faceVec = vec
//        }
//
//        // Scene embedding
//        let sceneVec = computeSceneEmbedding(from: cg)
//
//        return (faceVec, sceneVec)
//    }
//
//}
//
