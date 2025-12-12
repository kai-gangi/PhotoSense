import SwiftUI
import Photos

struct PhotoViewerModal: View {
    let photoIds: [String]
    @Binding var isPresented: Bool

    @State private var index = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TabView(selection: $index) {
                ForEach(photoIds.indices, id: \.self) { i in
                    ZoomablePhotoView(photoId: photoIds[i])
                        .tag(i)
                }
            }
            .tabViewStyle(.page)
            .background(Color.black)

            Button {
                isPresented = false
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.white)
                    .padding()
            }
        }
        .ignoresSafeArea()
    }
}


// MARK: - Zoomable Photo
struct ZoomablePhotoView: View {
    let photoId: String
    @State private var img: UIImage?

    @State private var scale: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            Group {
                if let image = img {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(scale)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { scale = $0 }
                                .onEnded { _ in withAnimation { scale = 1 } }
                        )
                } else {
                    ProgressView().tint(.white)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .task { await load() }
        }
        .background(Color.black)
    }

    private func load() async {
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [photoId], options: nil)
        guard let asset = fetch.firstObject else { return }

        let opts = PHImageRequestOptions()
        opts.isSynchronous = false
        opts.deliveryMode = .highQualityFormat

        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 2000, height: 2000),
            contentMode: .aspectFit,
            options: opts
        ) { img, _ in
            if let img { self.img = img }
        }
    }
}
