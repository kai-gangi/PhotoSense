import Photos
import UIKit

extension PHImageManager {
    func requestThumbnail(
        for asset: PHAsset,
        size: CGSize = CGSize(width: 96, height: 96)
    ) async -> UIImage? {
        await withCheckedContinuation { continuation in
            let opts = PHImageRequestOptions()
            opts.resizeMode = .fast
            opts.deliveryMode = .fastFormat
            opts.isSynchronous = false

            self.requestImage(
                for: asset,
                targetSize: size,
                contentMode: .aspectFill,
                options: opts
            ) { img, _ in
                continuation.resume(returning: img)
            }
        }
    }
    
        func requestImageSync(for asset: PHAsset,
                              targetSize: CGSize = CGSize(width: 512, height: 512),
                              contentMode: PHImageContentMode = .aspectFit) -> UIImage?
        {
            let options = PHImageRequestOptions()
            options.isSynchronous = true
            options.deliveryMode = .highQualityFormat

            var resultImage: UIImage?

            PHImageManager.default().requestImage(for: asset,
                                                  targetSize: targetSize,
                                                  contentMode: contentMode,
                                                  options: options) { image, _ in
                resultImage = image
            }

            return resultImage
        }
    
}
