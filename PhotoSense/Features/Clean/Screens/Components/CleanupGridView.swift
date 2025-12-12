import SwiftUI
import Photos

struct CleanupGridView: View {
    let title: String
    let photos: [PhotoMetadata]
    var preselectAll: Bool = true
    let onDelete: ([PhotoMetadata]) -> Void

    @State private var snapshot: [PhotoMetadata] = []
    @State private var selected = Set<String>()
    @State private var isDeleting = false
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 8)
    ]

    var body: some View {
        VStack(spacing: 0) {
            if snapshot.isEmpty {
                emptyView
            } else {
                contentView
            }
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear { freezeSnapshot() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if !snapshot.isEmpty {
                    Menu {
                        Button("Select All") {
                            HapticManager.lightTap()
                            selected = Set(snapshot.map { $0.id })
                        }
                        Button("Deselect All") {
                            HapticManager.lightTap()
                            selected.removeAll()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundColor(.cyan)
                    }
                }
            }
        }
    }
    
    // MARK: - Empty View
    
    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 56))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.green, .cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Text("All Clear!")
                .font(.title2.bold())
                .foregroundColor(.white)
            
            Text("No items found in this category.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Content View
    
    private var contentView: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                // Group by month
                let grouped = Dictionary(grouping: snapshot) { photo in
                    Calendar.current.startOfMonth(for: photo.date ?? Date())
                }
                let sortedKeys = grouped.keys.sorted(by: >)
                
                LazyVStack(spacing: 24) {
                    ForEach(sortedKeys, id: \.self) { monthStart in
                        if let photos = grouped[monthStart] {
                            MonthSection(
                                date: monthStart,
                                photos: photos,
                                selectedIDs: selected,
                                onToggle: { toggle($0) },
                                onSelectAll: { toggleSelectMonth(photos) }
                            )
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
            
            bottomBar
        }
    }
    
    // MARK: - Bottom Bar
    
    private var bottomBar: some View {
        VStack(spacing: 0) {
            Divider()
                .background(Color.white.opacity(0.1))
            
            VStack(spacing: 12) {
                // Stats row
                HStack {
                    Label(
                        selectedStorageSize,
                        systemImage: "arrow.down.circle.fill"
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.cyan)
                    
                    Spacer()
                    
                    Text("\(selected.count) selected")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
                
                // Delete button
                Button {
                    HapticManager.mediumTap()
                    deleteSelected()
                } label: {
                    HStack(spacing: 8) {
                        if isDeleting {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.9)
                        } else {
                            Image(systemName: "trash.fill")
                        }
                        Text(isDeleting ? "Deleting…" : "Delete Selected")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(selected.isEmpty ? Color.white.opacity(0.1) : Color.red)
                    )
                    .foregroundColor(selected.isEmpty ? .white.opacity(0.3) : .white)
                }
                .disabled(selected.isEmpty || isDeleting)
            }
            .padding()
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
            )
        }
    }
    
    // MARK: - Computed
    
    private var selectedStorageSize: String {
        "\(selected.count) photos"
    }

    // MARK: - Actions

    private func freezeSnapshot() {
        snapshot = photos
        if preselectAll {
            selected = Set(photos.map { $0.id })
        }
    }

    private func toggle(_ p: PhotoMetadata) {
        HapticManager.lightTap()
        if selected.contains(p.id) {
            selected.remove(p.id)
        } else {
            selected.insert(p.id)
        }
    }
    
    private func toggleSelectMonth(_ photos: [PhotoMetadata]) {
        HapticManager.lightTap()
        let ids = photos.map { $0.id }
        let allSelected = ids.allSatisfy { selected.contains($0) }
        
        if allSelected {
            for id in ids {
                selected.remove(id)
            }
        } else {
            for id in ids {
                selected.insert(id)
            }
        }
    }
    
    private func deleteSelected() {
        guard !selected.isEmpty else { return }
        isDeleting = true
        
        let toDelete = snapshot.filter { selected.contains($0.id) }
        let idsToDelete = toDelete.map { $0.id }
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: idsToDelete, options: nil)
        
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assets)
        }, completionHandler: { success, error in
            Task { @MainActor in
                if success {
                    onDelete(toDelete)
                    if selected.count == snapshot.count {
                        dismiss()
                    } else {
                        snapshot.removeAll { selected.contains($0.id) }
                        selected.removeAll()
                    }
                } else if let error {
                    print("Delete error:", error)
                }
                isDeleting = false
            }
        })
    }
}

// MARK: - Month Section

private struct MonthSection: View {
    let date: Date
    let photos: [PhotoMetadata]
    let selectedIDs: Set<String>
    let onToggle: (PhotoMetadata) -> Void
    let onSelectAll: () -> Void
    
    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 8)
    ]
    
    private var allSelected: Bool {
        photos.allSatisfy { selectedIDs.contains($0.id) }
    }
    
    private var monthFormatter: DateFormatter {
        let df = DateFormatter()
        df.dateFormat = "MMMM yyyy"
        return df
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(monthFormatter.string(from: date))
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text("\(photos.count) items")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
                
                Spacer()
                
                Button(action: onSelectAll) {
                    HStack(spacing: 4) {
                        Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(allSelected ? .cyan : .white.opacity(0.5))
                        Text("Select All")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
            }
            
            // Photo grid
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(photos, id: \.id) { photo in
                    CleanupTileView(
                        photo: photo,
                        size: 100,
                        isSelected: selectedIDs.contains(photo.id)
                    ) {
                        onToggle(photo)
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
    }
}

// MARK: - Calendar Extension

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let components = dateComponents([.year, .month], from: date)
        return self.date(from: components) ?? date
    }
}
