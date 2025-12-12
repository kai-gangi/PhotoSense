import UIKit

enum SimilarityHasher {

    /// Compute an 8x8 perceptual hash (average hash) for the given image.
    static func hash(for image: UIImage) -> UInt64? {
        guard let cgImage = image.cgImage else { return nil }

        let width = 8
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

        context.interpolationQuality = .low
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        // Average intensity
        let sum = pixels.reduce(0) { $0 + Int($1) }
        let avg = sum / pixels.count

        // Build 64-bit hash: bit = 1 if pixel >= avg
        var hash: UInt64 = 0
        for (i, px) in pixels.enumerated() {
            if Int(px) >= avg {
                hash |= (1 << UInt64(i))
            }
        }
        return hash
    }

    /// Hamming distance between two 64-bit hashes.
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
