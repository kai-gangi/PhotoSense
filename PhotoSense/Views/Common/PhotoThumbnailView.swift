//
//  PhotoThumbnailView.swift
//  PhotoSense
//
//  Purpose:
//  Lightweight thumbnail renderer for a PHAsset referenced by its localIdentifier.
//
//  Responsibilities:
//  - Asynchronously fetch a thumbnail image
//  - Show a placeholder while loading (or fallback text on failure)
//  - Provide simple styling (corner radius, optional border)
//  - Expose accessibility identifiers for UI testing
//
//  Configuration:
//  - Customizable square size & corner radius
//  - Optional border visibility
//
//  Notes:
//  - Uses PHImageManager requestImage (no caching preheating here; add if needed later)
//  - Guards against late asynchronous responses via a request token
//

import SwiftUI
import Photos

struct PhotoThumbnailView: View {
    // MARK: - Input
    let localIdentifier: String
    let size: CGFloat
    let cornerRadius: CGFloat
    let showBorder: Bool
    
    // MARK: - State
    @State private var image: UIImage? = nil
    @State private var requestToken = UUID()
    
    // MARK: - Init
    init(
        localIdentifier: String,
        size: CGFloat = 140,
        cornerRadius: CGFloat = 18,
        showBorder: Bool = true
    ) {
        self.localIdentifier = localIdentifier
        self.size = size
        self.cornerRadius = cornerRadius
        self.showBorder = showBorder
    }
    
    var body: some View {
        // ...existing code...
        HStack {
            Spacer()
            ZStack {
                content
            }
            Spacer()
        }
        .frame(width: size + 20) // keep horizontal centering similar
        .padding(.vertical, 6)
        .onAppear(perform: fetchImage)
        .accessibilityIdentifier("Thumbnail-\(localIdentifier)")
        // ...existing code...
    }
    
    // MARK: - Content
    private var content: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity.combined(with: .scale))
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(showBorder ? Color.gray.opacity(0.35) : .clear, lineWidth: showBorder ? 2 : 0)
        )
        .shadow(color: Color.black.opacity(image == nil ? 0 : 0.08), radius: 6, x: 0, y: 2)
        .animation(.easeInOut(duration: 0.18), value: image != nil)
    }
    
    private var placeholder: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.gray.opacity(0.12))
            .overlay(
                Text("Loading")
                    .font(.caption2.weight(.medium))
                    .foregroundColor(.secondary)
            )
    }
    
    // MARK: - Image Fetch
    private func fetchImage() {
        let token = UUID()
        requestToken = token
        
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = assets.firstObject else { return }
        
        let options = PHImageRequestOptions()
        options.isSynchronous = false
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: size * 0.9, height: size * 0.9),
            contentMode: .aspectFill,
            options: options
        ) { img, _ in
            guard requestToken == token else { return } // ignore stale callback
            self.image = img
        }
    }
}