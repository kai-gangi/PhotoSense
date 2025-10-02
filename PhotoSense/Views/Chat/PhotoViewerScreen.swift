//
//  PhotoViewerScreen.swift
//  PhotoSense
//
//  Purpose:
//  Displays a grid of photos (by PHAsset local identifiers) in a modal sheet,
//  allowing quick visual review.
//
//  Responsibilities:
//  - Render adaptive grid of thumbnails
//  - Provide dismissal affordance
//  - Show empty state when no photos
//
//  Configuration:
//  - Accepts an array of localIdentifiers
//  - Optional thumbnail sizing & spacing
//  - Optional onClose callback for programmatic reactions
//
//  Concurrency:
//  - UI only; image loading happens inside PhotoDetailView / PhotoThumbnailView
//
//  Accessibility:
//  - Grid and close button include identifiers for UI tests.
//

import SwiftUI

@MainActor
struct PhotoViewerScreen: View {
    /// Local identifiers of the PHAssets to display.
    let photoIds: [String]
    /// Called after sheet dismissal (optional).
    var onClose: (() -> Void)? = nil
    /// Target thumbnail edge length.
    private let thumbnailSize: CGFloat
    /// Grid spacing.
    private let gridSpacing: CGFloat
    
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Init
    init(
        photoIds: [String],
        thumbnailSize: CGFloat = 120,
        gridSpacing: CGFloat = 10,
        onClose: (() -> Void)? = nil
    ) {
        self.photoIds = photoIds
        self.thumbnailSize = thumbnailSize
        self.gridSpacing = gridSpacing
        self.onClose = onClose
    }
    
    // MARK: - Layout
    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: thumbnailSize), spacing: gridSpacing)]
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if photoIds.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: gridSpacing) {
                            ForEach(photoIds, id: \.self) { id in
                                PhotoDetailView(localIdentifier: id)
                                    .frame(width: thumbnailSize, height: thumbnailSize)
                                    .cornerRadius(12)
                                    .accessibilityIdentifier("PhotoThumb-\(id)")
                            }
                        }
                        .padding()
                        .animation(.easeInOut(duration: 0.2), value: photoIds.count)
                    }
                    .accessibilityIdentifier("PhotoViewerGrid")
                }
            }
            .navigationTitle("Photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                        onClose?()
                    }
                    .foregroundColor(.white)
                    .accessibilityIdentifier("PhotoViewerDoneButton")
                }
            }
        }
    }
    
    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48))
                .foregroundColor(.white.opacity(0.4))
            Text("No Photos")
                .font(.headline)
                .foregroundColor(.white.opacity(0.85))
            Text("There are no photos to display right now.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundColor(.white.opacity(0.55))
                .padding(.horizontal, 32)
        }
        .accessibilityIdentifier("PhotoViewerEmptyState")
    }
}

