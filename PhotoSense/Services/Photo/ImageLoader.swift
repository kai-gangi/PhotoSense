//
//  ImageLoader.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//

import UIKit
import Photos

/// Loads images from the photo library by asset or identifier.
final class ImageLoader {
    static let shared = ImageLoader()
    private let imageManager = PHCachingImageManager()
    private let queue = DispatchQueue(label: "com.photosense.imageloader", qos: .userInitiated)
    private init() {
        imageManager.allowsCachingHighQualityImages = true
    }
    /// Loads an image by local identifier.
    func loadImage(
        id: String,
        targetSize: CGSize,
        contentMode: PHImageContentMode = .aspectFill,
        completion: @escaping (UIImage?) -> Void
    ) {
        queue.async {
            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
            guard let asset = fetchResult.firstObject else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            self.loadImage(asset: asset, targetSize: targetSize, contentMode: contentMode, completion: completion)
        }
    }
    /// Loads an image from a PHAsset.
    func loadImage(
        asset: PHAsset,
        targetSize: CGSize,
        contentMode: PHImageContentMode = .aspectFill,
        completion: @escaping (UIImage?) -> Void
    ) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        imageManager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: contentMode,
            options: options
        ) { image, info in
            let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
            if !isDegraded {
                completion(image)
            }
        }
    }
    
    /// Async version for SwiftUI
    func loadImage(
        id: String,
        targetSize: CGSize,
        contentMode: PHImageContentMode = .aspectFill
    ) async -> UIImage? {
        await withCheckedContinuation { continuation in
            loadImage(id: id, targetSize: targetSize, contentMode: contentMode) { image in
                continuation.resume(returning: image)
            }
        }
    }
}
