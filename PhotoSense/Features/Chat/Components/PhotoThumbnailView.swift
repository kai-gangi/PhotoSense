import SwiftUI
import Photos

struct PhotoThumbnailView: View {
    let localIdentifier: String
    var size: CGFloat = 100

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.white.opacity(0.1)
                ProgressView().tint(.white)
            }
        }
        .frame(width: size, height: size)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .task { await loadImage() }
    }
}

extension PhotoThumbnailView {

    /// Loads a small thumbnail for display in grids, cards, etc.
    private func loadImage() async {
        guard image == nil else { return }

        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = fetch.firstObject else { return }

        let target = CGSize(width: size * 2, height: size * 2)   // Retina quality

        let opts = PHImageRequestOptions()
        opts.deliveryMode = .fastFormat
        opts.resizeMode = .fast
        opts.isSynchronous = false
        opts.isNetworkAccessAllowed = true

        await MainActor.run {
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: target,
                contentMode: .aspectFill,
                options: opts
            ) { img, _ in
                if let img { self.image = img }
            }
        }
    }
}
