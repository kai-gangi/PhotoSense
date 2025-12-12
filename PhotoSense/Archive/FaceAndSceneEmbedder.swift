////
////  FaceAndSceneEmbedder.swift
////  PhotoSense
////
////  Created by Kai Gangi on 12/10/25.
////
//
//import Foundation
//import Photos
//import UIKit
//import Vision
//import CoreML
//
//struct DualEmbedding {
//    let face: Data?
//    let scene: Data?
//}
//
//final class FaceAndSceneEmbedder {
//
//    private let imageManager = PHImageManager.default()
//    private let faceModel: VNCoreMLModel
//    private let sceneModel: VNCoreMLModel
//
//    init() {
//        // Load face model
//        let faceML = try! MobileFaceNet(configuration: MLModelConfiguration()).model
//        self.faceModel = try! VNCoreMLModel(for: faceML)
//
//        // Load scene model (placeholder — replace with real model)
//        let sceneML = try! MobileFaceNet(configuration: MLModelConfiguration()).model
//        self.sceneModel = try! VNCoreMLModel(for: sceneML)
//    }
//
//    // MARK: - Public unified embedder
//
//    func computeEmbedding(for id: String) async -> DualEmbedding? {
//        guard let asset = fetchAsset(id: id),
//              let uiImage = await loadSmallImage(asset: asset),
//              let cg = uiImage.cgImage else {
//            return nil
//        }
//
//        let face = computeFaceEmbedding(from: cg)
//        let scene = computeSceneEmbedding(from: cg)
//
//        return DualEmbedding(
//            face: face?.toData(),
//            scene: scene?.toData()
//        )
//    }
//}
//
//extension FaceAndSceneEmbedder {
//    private func fetchAsset(id: String) -> PHAsset? {
//        PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
//    }
//}
//
//extension FaceAndSceneEmbedder {
//    private func loadSmallImage(asset: PHAsset) async -> UIImage? {
//        await withCheckedContinuation { cont in
//            let opts = PHImageRequestOptions()
//            opts.deliveryMode = .fastFormat
//            opts.resizeMode = .exact
//            opts.isSynchronous = false
//
//            let size = CGSize(width: 224, height: 224)
//
//            imageManager.requestImage(
//                for: asset,
//                targetSize: size,
//                contentMode: .aspectFill,
//                options: opts
//            ) { img, _ in
//                cont.resume(returning: img)
//            }
//        }
//    }
//}
//
//extension FaceAndSceneEmbedder {
//    private func computeFaceEmbedding(from cg: CGImage) -> [Float]? {
//        let req = VNDetectFaceRectanglesRequest()
//        let handler = VNImageRequestHandler(cgImage: cg)
//
//        try? handler.perform([req])
//
//        guard let face = req.results?.first else { return nil }
//
//        let box = face.boundingBox
//        let w = CGFloat(cg.width)
//        let h = CGFloat(cg.height)
//        let rect = CGRect(
//            x: box.origin.x * w,
//            y: (1 - box.origin.y - box.height) * h,
//            width: box.width * w,
//            height: box.height * h
//        )
//
//        guard let crop = cg.cropping(to: rect) else { return nil }
//
//        return runEmbedding(model: faceModel, cgImage: crop)
//    }
//}
//
//extension FaceAndSceneEmbedder {
//    private func computeSceneEmbedding(from cg: CGImage) -> [Float]? {
//        return runEmbedding(model: sceneModel, cgImage: cg)
//    }
//}
//
//extension FaceAndSceneEmbedder {
//    private func runEmbedding(model: VNCoreMLModel, cgImage: CGImage) -> [Float]? {
//        let req = VNCoreMLRequest(model: model)
//        req.imageCropAndScaleOption = .scaleFill
//
//        let handler = VNImageRequestHandler(cgImage: cgImage)
//
//        try? handler.perform([req])
//
//        guard let obs = req.results?.first as? VNCoreMLFeatureValueObservation,
//              let array = obs.featureValue.multiArrayValue else {
//            return nil
//        }
//
//        return array.toFloatArray()
//    }
//}
//
//extension Array where Element == Float {
//    func toData() -> Data {
//        var v = self
//        return Data(bytes: &v, count: v.count * MemoryLayout<Float>.stride)
//    }
//}
//
