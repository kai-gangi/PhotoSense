import SwiftUI
import Photos

struct PhotoResultsSheet: View {
    let photoIds: [String]
    @Binding var isPresented: Bool
    
    @State private var selectedIds: Set<String>
    @State private var validPhotoIds: [String] = []
    @State private var showDeleteConfirm = false
    @State private var showAlbumNamePrompt = false
    @State private var albumName = ""
    @State private var isDeleting = false
    @State private var isCreatingAlbum = false
    @State private var statusMessage: String?
    
    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]
    
    init(photoIds: [String], isPresented: Binding<Bool>) {
        self.photoIds = photoIds
        self._isPresented = isPresented
        // All selected by default
        self._selectedIds = State(initialValue: Set(photoIds))
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Gradient background
                LinearGradient(
                    colors: [Color.black, Color(white: 0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Selection header
                    selectionHeader
                    
                    // Photo grid
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 2) {
                            ForEach(Array(validPhotoIds.enumerated()), id: \.element) { index, id in
                                PhotoSelectionCell(
                                    localIdentifier: id,
                                    isSelected: selectedIds.contains(id),
                                    onTap: {
                                        HapticManager.selection()
                                        toggleSelection(id)
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 2)
                        .padding(.bottom, 100)
                    }
                    
                    // Bottom action bar
                    actionBar
                }
                
                if let message = statusMessage {
                    statusOverlay(message: message)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: statusMessage != nil)
            .navigationTitle("\(validPhotoIds.count) Photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        HapticManager.lightTap()
                        isPresented = false
                    }
                    .foregroundColor(.cyan)
                }
            }
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .alert("Delete \(selectedIds.count) Photos?", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                HapticManager.warning()
                deleteSelectedPhotos()
            }
        } message: {
            Text("This will move the selected photos to Recently Deleted.")
        }
        .alert("Create Album", isPresented: $showAlbumNamePrompt) {
            TextField("Album name", text: $albumName)
            Button("Cancel", role: .cancel) {
                albumName = ""
            }
            Button("Create") {
                HapticManager.success()
                createAlbum()
            }
        } message: {
            Text("Enter a name for the new album with \(selectedIds.count) photos.")
        }
        .onAppear(perform: filterValidPhotoIds)
    }
    
    // MARK: - Selection Header
    
    private var selectionHeader: some View {
        HStack {
            Text("\(selectedIds.count) of \(validPhotoIds.count) selected")
                .font(.subheadline.weight(.medium))
                .foregroundColor(.white.opacity(0.7))
                .contentTransition(.numericText())
            Spacer()
            Button {
                HapticManager.lightTap()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    if selectedIds.count == validPhotoIds.count {
                        selectedIds.removeAll()
                    } else {
                        selectedIds = Set(validPhotoIds)
                    }
                }
            } label: {
                Text(selectedIds.count == validPhotoIds.count ? "Deselect All" : "Select All")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.cyan)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
        )
    }
    
    // MARK: - Action Bar
    
    private var actionBar: some View {
        HStack(spacing: 12) {
            // Delete button
            Button {
                HapticManager.mediumTap()
                showDeleteConfirm = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Delete")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [.red, .orange.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .red.opacity(0.3), radius: 8)
            }
            .disabled(selectedIds.isEmpty || isDeleting || isCreatingAlbum)
            .opacity(selectedIds.isEmpty ? 0.5 : 1)
            
            // Create Album button
            Button {
                HapticManager.mediumTap()
                showAlbumNamePrompt = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Create Album")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [.cyan, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .cyan.opacity(0.3), radius: 8)
            }
            .disabled(selectedIds.isEmpty || isDeleting || isCreatingAlbum)
            .opacity(selectedIds.isEmpty ? 0.5 : 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.1), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 1),
                    alignment: .top
                )
        )
    }
    
    // MARK: - Status Overlay
    
    private func statusOverlay(message: String) -> some View {
        VStack(spacing: 16) {
            if isDeleting || isCreatingAlbum {
                // Loading indicator
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.2), lineWidth: 3)
                        .frame(width: 50, height: 50)
                    
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(
                            LinearGradient(colors: [.cyan, .purple], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 50, height: 50)
                        .rotationEffect(.degrees(isDeleting || isCreatingAlbum ? 360 : 0))
                        .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isDeleting || isCreatingAlbum)
                }
            } else {
                // Success checkmark
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(colors: [.green, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 50, height: 50)
                        .shadow(color: .green.opacity(0.5), radius: 10)
                    
                    Image(systemName: "checkmark")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            
            Text(message)
                .font(.headline)
                .foregroundColor(.white)
        }
        .padding(28)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.5), radius: 20)
    }
    
    // MARK: - Actions
    
    private func toggleSelection(_ id: String) {
        if selectedIds.contains(id) {
            selectedIds.remove(id)
        } else {
            selectedIds.insert(id)
        }
    }
    
    private func deleteSelectedPhotos() {
        guard !selectedIds.isEmpty else { return }
        
        isDeleting = true
        statusMessage = "Deleting photos..."
        
        let idsToDelete = Array(selectedIds)
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: idsToDelete, options: nil)
        
        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.deleteAssets(fetchResult)
        } completionHandler: { success, error in
            DispatchQueue.main.async {
                isDeleting = false
                if success {
                    statusMessage = "Deleted \(idsToDelete.count) photos"
                    // Remove deleted photos from selection
                    selectedIds.subtract(idsToDelete)
                    
                    // Dismiss after a moment
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        statusMessage = nil
                        isPresented = false
                    }
                } else {
                    statusMessage = "Failed to delete photos"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        statusMessage = nil
                    }
                }
            }
        }
    }
    
    private func createAlbum() {
        guard !selectedIds.isEmpty, !albumName.isEmpty else { return }
        
        isCreatingAlbum = true
        statusMessage = "Creating album..."
        
        let idsToAdd = Array(selectedIds)
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: idsToAdd, options: nil)
        
        var albumPlaceholder: PHObjectPlaceholder?
        
        PHPhotoLibrary.shared().performChanges {
            let createRequest = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: albumName)
            albumPlaceholder = createRequest.placeholderForCreatedAssetCollection
        } completionHandler: { success, error in
            guard success, let placeholder = albumPlaceholder else {
                DispatchQueue.main.async {
                    isCreatingAlbum = false
                    statusMessage = "Failed to create album"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        statusMessage = nil
                    }
                }
                return
            }
            
            // Add photos to album
            let albumFetch = PHAssetCollection.fetchAssetCollections(
                withLocalIdentifiers: [placeholder.localIdentifier],
                options: nil
            )
            
            guard let album = albumFetch.firstObject else { return }
            
            PHPhotoLibrary.shared().performChanges {
                guard let addRequest = PHAssetCollectionChangeRequest(for: album) else { return }
                addRequest.addAssets(fetchResult)
            } completionHandler: { addSuccess, addError in
                DispatchQueue.main.async {
                    isCreatingAlbum = false
                    if addSuccess {
                        statusMessage = "Created '\(albumName)' with \(idsToAdd.count) photos"
                        albumName = ""
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            statusMessage = nil
                        }
                    } else {
                        statusMessage = "Failed to add photos to album"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            statusMessage = nil
                        }
                    }
                }
            }
        }
    }
    
    private func filterValidPhotoIds() {
        // Filter out photoIds that do not exist in the Photos library
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: photoIds, options: nil)
        var found: [String] = []
        assets.enumerateObjects { asset, _, _ in
            found.append(asset.localIdentifier)
        }
        validPhotoIds = found
        // Optionally, update selectedIds to only include valid ones
        selectedIds = selectedIds.intersection(Set(found))
        if found.count != photoIds.count {
            print("[PhotoResultsSheet] Filtered out \(photoIds.count - found.count) missing assets. Only showing \(found.count) valid photos.")
        }
    }
}

// MARK: - Photo Selection Cell

struct PhotoSelectionCell: View {
    let localIdentifier: String
    let isSelected: Bool
    let onTap: () -> Void
    
    @State private var image: UIImage?
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                // Photo
                if let img = image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.width)
                        .clipped()
                } else {
                    Color.white.opacity(0.1)
                        .frame(width: geo.size.width, height: geo.size.width)
                }
                
                // Selection indicator
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.blue : Color.black.opacity(0.3))
                        .frame(width: 24, height: 24)
                    
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .padding(6)
                
                // Selection overlay
                if isSelected {
                    Color.blue.opacity(0.2)
                }
            }
            .frame(width: geo.size.width, height: geo.size.width)
        }
        .aspectRatio(1, contentMode: .fit)
        .onTapGesture(perform: onTap)
        .task { await loadImage() }
    }
    
    private func loadImage() async {
        guard image == nil else { return }
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = fetch.firstObject else {
            print("[PhotoSelectionCell] Asset not found for localIdentifier: \(localIdentifier)")
            return
        }
        let size = CGSize(width: 300, height: 300)
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .fastFormat
        opts.resizeMode = .fast
        opts.isNetworkAccessAllowed = true
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: size,
            contentMode: .aspectFill,
            options: opts
        ) { img, _ in
            if let img { self.image = img }
        }
    }
}
