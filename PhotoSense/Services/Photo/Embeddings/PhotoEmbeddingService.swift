////
////  PhotoEmbeddingService.swift
////  PhotoSense
////
////  Created by Kai Gangi on 12/11/25.
////
//
//import Foundation
//import Photos
//import CoreGraphics
//import UIKit
//import CoreML
//import Vision
//
//struct EmbeddingResult {
//    let faceEmbedding: [Float]?
//    let sceneEmbedding: [Float]?
//    let duplicateHash: String?
//}
//
//protocol PhotoEmbeddingServiceProtocol: Sendable {
//    func computeEmbeddings(for asset: PHAsset) -> EmbeddingResult
//}
//
//final class PhotoEmbeddingService: PhotoEmbeddingServiceProtocol, @unchecked Sendable {
//
//    // TODO: inject/initialize your ML models here
//    // private let faceModel: MLModel
//    // private let sceneModel: MLModel
//
//    func computeEmbeddings(for asset: PHAsset) -> EmbeddingResult {
//        // Synchronous for now; in a real impl you may want async
//        let image = requestImageSync(for: asset, targetSize: CGSize(width: 512, height: 512))
//
//        guard let uiImage = image else {
//            return EmbeddingResult(faceEmbedding: nil, sceneEmbedding: nil, duplicateHash: nil)
//        }
//
//        // TODO: replace these with real ML calls
//        let faceEmbedding: [Float]? = nil // faceEmbedding(from: uiImage)
//        let sceneEmbedding: [Float]? = nil // sceneEmbedding(from: uiImage)
//        let hash = perceptualHash(from: uiImage)
//
//        return EmbeddingResult(
//            faceEmbedding: faceEmbedding,
//            sceneEmbedding: sceneEmbedding,
//            duplicateHash: hash
//        )
//    }
//
//    private func requestImageSync(for asset: PHAsset, targetSize: CGSize) -> UIImage? {
//        let options = PHImageRequestOptions()
//        options.isSynchronous = true
//        options.deliveryMode = .highQualityFormat
//        options.resizeMode = .fast
//
//        var resultImage: UIImage?
//        PHImageManager.default().requestImage(
//            for: asset,
//            targetSize: targetSize,
//            contentMode: .aspectFill,
//            options: options
//        ) { image, _ in
//            resultImage = image
//        }
//
//        return resultImage
//    }
//
//    // MARK: - Duplicate hash (simple placeholder)
//
//    private func perceptualHash(from image: UIImage) -> String {
//        // Placeholder: convert to small grayscale & hash bits as hex string.
//        // Replace with a real pHash/aHash implementation later.
//        return UUID().uuidString
//    }
//}
