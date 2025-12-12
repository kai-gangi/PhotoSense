import SwiftUI
import Photos

struct CleanupTileView: View {
    let photo: PhotoMetadata
    let size: CGFloat
    let isSelected: Bool
    var showBestBadge: Bool = false
    var onTap: () -> Void

    @State private var image: UIImage?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack(alignment: .topLeading) {
                thumbnail
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(isSelected ? Color.cyan : Color.clear, lineWidth: 3)
                    )
                    .overlay(
                        // Darken selected items slightly
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? Color.black.opacity(0.15) : Color.clear)
                    )
                
                // Best badge - top left corner
                if showBestBadge {
                    Text("Best")
                        .font(.caption2.bold())
                        .foregroundColor(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(.yellow)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 2)
                        .padding(8)
                }
            }

            // Checkmark - top right corner
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(isSelected ? .cyan : .white.opacity(0.7))
                .shadow(color: .black.opacity(0.5), radius: 3, x: 0, y: 1)
                .padding(8)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            HapticManager.lightTap()
            onTap()
        }
    }

    private var thumbnail: some View {
        Group {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                Color(white: 0.15)
                    .overlay(
                        ProgressView()
                            .tint(.white.opacity(0.5))
                            .scaleEffect(0.8)
                    )
            }
        }
        .task(id: photo.id) {
            guard image == nil else { return }
            await load()
        }
    }

    private func load() async {
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [photo.id], options: nil)
        guard let asset = fetch.firstObject else { return }

        // Higher quality for crisp thumbnails
        let scale = await UIScreen.main.scale
        let targetSize = CGSize(width: size * scale, height: size * scale)
        
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .opportunistic
        opts.resizeMode = .exact
        opts.isNetworkAccessAllowed = true

        await MainActor.run {
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFill,
                options: opts
            ) { img, info in
                if let img {
                    self.image = img
                }
            }
        }
    }
}
