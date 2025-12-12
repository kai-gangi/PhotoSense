import SwiftUI
import Photos

struct PhotoPreviewGrid: View {
    let ids: [String]
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(ids, id: \.self) { id in
                PhotoThumbnailView(localIdentifier: id)
                    .frame(width: 70, height: 70)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .frame(maxWidth: 240)
    }
}
