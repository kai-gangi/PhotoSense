import UIKit

/// Provides perceptual hashing and Hamming distance for image similarity.
enum SimilarityHasher {
    /// Computes a 9x8 perceptual hash (dHash) for the given image.
    static func hash(for image: UIImage) -> UInt64? {
        guard let cgImage = image.cgImage else { return nil }
        let width = 9
        let height = 8
        let bitsPerComponent = 8
        let bytesPerRow = width
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let bitmapInfo = CGImageAlphaInfo.none.rawValue
        var pixels = [UInt8](repeating: 0, count: width * height)
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }
        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        var hash: UInt64 = 0
        var bitIndex = 0
        for row in 0..<height {
            for col in 0..<(width - 1) {
                let idx = row * width + col
                let leftPixel = pixels[idx]
                let rightPixel = pixels[idx + 1]
                if leftPixel > rightPixel {
                    hash |= (1 << UInt64(bitIndex))
                }
                bitIndex += 1
            }
        }
        return hash
    }
    /// Computes Hamming distance between two 64-bit hashes.
    static func hammingDistance(_ a: UInt64, _ b: UInt64) -> Int {
        var x = a ^ b
        var count = 0
        while x != 0 {
            x &= (x - 1)
            count += 1
        }
        return count
    }

    /// Hex string representation for storage in Core Data.
    static func hexString(from hash: UInt64) -> String {
        String(hash, radix: 16, uppercase: false)
    }
}
