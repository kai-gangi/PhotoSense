//
//  PhotoDetailView.swift
//  PhotoSense
//
//  Purpose:
//  Renders a single PHAsset (by localIdentifier) at a larger size with optional zoom,
//  graceful loading state, and error fallback.
//
//  Responsibilities:
//  - Resolve PHAsset from localIdentifier
//  - Asynchronously request a high‑quality rendered image
//  - Prevent race conditions from overlapping requests (request token)
//  - Provide optional pinch-to-zoom interaction
//
//  Configuration:
//  - targetSize: Requested pixel size for PHImageManager
//  - contentMode: Aspect fill/fit rendering
//  - enableZoom: Toggle pinch zoom
//
//  Accessibility:
//  - Exposes an identifier for UI testing
//
//  Notes:
//  - Does not cache beyond the view lifecycle; wrap externally for reuse if needed.
//

import SwiftUI
import Photos

struct PhotoDetailView: View {
    // MARK: - Input
    let localIdentifier: String
    let targetSize: CGSize
    let contentMode: PHImageContentMode
    let enableZoom: Bool
    
    // MARK: - State
    @State private var image: UIImage?
    @State private var isLoading = false
    @State private var loadError: String?
    @State private var requestToken = UUID()
    @State private var zoomScale: CGFloat = 1
    
    // MARK: - Init
    init(
        localIdentifier: String,
        targetSize: CGSize = CGSize(width: 800, height: 800),
        contentMode: PHImageContentMode = .aspectFill,
        enableZoom: Bool = false
    ) {
        self.localIdentifier = localIdentifier
        self.targetSize = targetSize
        self.contentMode = contentMode
        self.enableZoom = enableZoom
    }
    
    var body: some View {
        ZStack {
            switch (image, loadError) {
            case (.some(let img), _):
                zoomable(Image(uiImage: img))
            case (nil, .some(let errorMsg)):
                errorView(message: errorMsg)
            default:
                loadingView
            }
        }
        .contentShape(Rectangle())
        .onAppear(perform: loadImage)
        .animation(.easeInOut(duration: 0.18), value: image != nil)
        .accessibilityIdentifier("PhotoDetail-\(localIdentifier)")
    }
    
    // MARK: - Subviews
    
    private var loadingView: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.25))
            .overlay(
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
            )
    }
    
    private func errorView(message: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28))
                .foregroundColor(.yellow)
            Text("Failed to load")
                .font(.headline)
                .foregroundColor(.white.opacity(0.85))
            Text(message)
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundColor(.white.opacity(0.6))
                .padding(.horizontal, 12)
            Button("Retry") {
                loadImage(force: true)
            }
            .font(.caption.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.15))
            .clipShape(Capsule())
        }
        .padding()
    }
    
    @ViewBuilder
    private func zoomable(_ imageView: Image) -> some View {
        if enableZoom {
            imageView
                .resizable()
                .aspectRatio(contentMode: swiftUIContentMode)
                .scaleEffect(zoomScale)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            zoomScale = min(max(value, 1), 4)
                        }
                        .onEnded { _ in
                            withAnimation(.spring()) {
                                if zoomScale < 1.05 { zoomScale = 1 }
                            }
                        }
                )
        } else {
            imageView
                .resizable()
                .aspectRatio(contentMode: swiftUIContentMode)
        }
    }
    
    private var swiftUIContentMode: ContentMode {
        contentMode == .aspectFill ? .fill : .fit
    }
    
    // MARK: - Image Loading
    
    // Wrapper with no parameters so it can be passed where a () -> Void is required (e.g. onAppear).
    private func loadImage() {
        loadImage(force: false)
    }
    
    private func loadImage(force: Bool = false) {
        guard !isLoading || force else { return }
        isLoading = true
        loadError = nil
        
        let token = UUID()
        requestToken = token
        
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = fetchResult.firstObject else {
            isLoading = false
            loadError = "Asset not found."
            return
        }
        
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        options.resizeMode = .exact
        
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: contentMode,
            options: options
        ) { result, info in
            guard requestToken == token else { return } // Ignore stale responses
            DispatchQueue.main.async {
                isLoading = false
                if let result {
                    image = result
                } else {
                    loadError = (info?[PHImageErrorKey] as? NSError)?.localizedDescription ?? "Unknown error."
                }
            }
        }
    }
}
