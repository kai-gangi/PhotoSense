import SwiftUI
import Photos

struct PhotoDetailView: View {
    let localIdentifier: String
    var targetSize = CGSize(width: 800, height: 800)
    var contentMode: PHImageContentMode = .aspectFill

    @State private var image: UIImage?
    @State private var loadError = false

    var body: some View {
        ZStack {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .clipped()
                    .transition(.opacity.animation(.easeInOut(duration: 0.15)))
            } else if loadError {
                Color.red.opacity(0.2)
            } else {
                Color.black.opacity(0.2) // Neutral placeholder
            }
        }
        .onAppear { loadImage() }
    }

    private func loadImage() {
        ImageLoader.shared.loadImage(
            id: localIdentifier,
            targetSize: targetSize,
            contentMode: contentMode
        ) { img in
            DispatchQueue.main.async {
                if let img { self.image = img }
                else { self.loadError = true }
            }
        }
    }
}
