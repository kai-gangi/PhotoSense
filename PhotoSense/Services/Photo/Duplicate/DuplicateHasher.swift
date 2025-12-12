import Foundation
import Photos
import CryptoKit

enum DuplicateHasher {

    static func loadFileData(for asset: PHAsset) async -> Data? {
        await withCheckedContinuation { continuation in
            guard let resource = PHAssetResource.assetResources(for: asset).first else {
                continuation.resume(returning: nil)
                return
            }

            let options = PHAssetResourceRequestOptions()
            options.isNetworkAccessAllowed = true

            var data = Data()

            PHAssetResourceManager.default().requestData(
                for: resource,
                options: options
            ) { chunk in
                data.append(chunk)
            } completionHandler: { error in
                if let error {
                    print("FileHashingService error:", error)
                    continuation.resume(returning: nil)
                } else {
                    continuation.resume(returning: data)
                }
            }
        }
    }

    static func sha256Hex(for data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
