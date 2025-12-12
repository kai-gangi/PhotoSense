import SwiftUI
import Photos

struct CleanupThumbnailImage: View {
    let photoId: String
    let size: CGFloat
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.gray.opacity(0.3)
                    .overlay(ProgressView().tint(.white))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .clipped()
        .task { await loadImageIfNeeded() }
    }

    private func loadImageIfNeeded() async {
        guard image == nil else { return }

        // Fetch PHAsset
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [photoId], options: nil)
        guard let asset = fetch.firstObject else { return }

        let opts = PHImageRequestOptions()
        opts.deliveryMode = .opportunistic   // fast low-res + high-res upgrade
        opts.resizeMode = .exact             // request EXACT size to avoid blur scaling
        opts.isSynchronous = false
        opts.isNetworkAccessAllowed = true   // support iCloud
        
        // request at higher res than display size (adds crispness)
        let target = CGSize(width: size * 3, height: size * 3)

        await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: target,
                contentMode: .aspectFill,
                options: opts
            ) { img, info in

                // Photos may deliver multiple images (low-res then high-res)
                // So we always update if the image is non-nil.
                if let img {
                    self.image = img
                }

                // Only stop continuation after first callback
                if let finished = info?[PHImageResultIsDegradedKey] as? Bool, finished == false {
                    continuation.resume()
                }
            }
        }
    }
}
