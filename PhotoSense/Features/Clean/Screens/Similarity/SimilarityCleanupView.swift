import SwiftUI
import CoreData
import Photos

@MainActor
struct SimilarityCleanupView: View {

    @State private var groups: [SimilarityGroup] = []
    @State private var selected: Set<String> = []
    @State private var isLoading = true
    @State private var isDeleting = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            if isLoading {
                loadingView
            } else if groups.isEmpty {
                emptyView
            } else {
                contentView
            }
        }
        .background(Color.black.ignoresSafeArea())
        .task { await loadGroups() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if !groups.isEmpty {
                    Menu {
                        Button("Select All Duplicates") {
                            HapticManager.lightTap()
                            selectAllSimilar()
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
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(.cyan)
            Text("Finding similar photos…")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Empty View
    
    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.stack")
                .font(.system(size: 56))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.purple, .cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Text("No Similar Photos")
                .font(.title2.bold())
                .foregroundColor(.white)
            
            Text("We couldn't find any visually similar photos.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Content View
    
    private var contentView: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 24) {
                    ForEach(groups) { group in
                        SimilarGroupSection(
                            group: group,
                            selectedIDs: selected,
                            onToggle: { photo in
                                HapticManager.lightTap()
                                if selected.contains(photo.id) {
                                    selected.remove(photo.id)
                                } else {
                                    selected.insert(photo.id)
                                }
                            },
                            onSelectAll: {
                                toggleSelectAllInGroup(group)
                            }
                        )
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

    // MARK: - Load Groups (time-based clustering)

    private func loadGroups() async {
        isLoading = true

        let context = PersistenceController.shared.container.viewContext

        await MainActor.run {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "date != nil")
            req.sortDescriptors = [NSSortDescriptor(keyPath: \PhotoMetadata.date, ascending: true)]

            let photos = (try? context.fetch(req)) ?? []
            guard photos.count > 1 else {
                groups = []
                isLoading = false
                return
            }

            // Group photos taken within 5 seconds of each other
            let maxTimeGap: TimeInterval = 5.0
            let maxHashDistance = 3

            var bucket: [SimilarityGroup] = []
            var currentGroup: [PhotoMetadata] = []
            var lastDate: Date?

            func parseHash(_ s: String?) -> UInt64? {
                guard let s = s else { return nil }
                return UInt64(s, radix: 16)
            }

            // Helper: cluster by hash similarity (single-linkage, greedy)
            func clusterByHash(_ photos: [PhotoMetadata]) -> [[PhotoMetadata]] {
                var clusters: [[PhotoMetadata]] = []
                var used = Set<String>()
                for photo in photos {
                    guard !used.contains(photo.id), let h1 = parseHash(photo.perceptualHash) else { continue }
                    var cluster = [photo]
                    used.insert(photo.id)
                    for other in photos where !used.contains(other.id) {
                        if let h2 = parseHash(other.perceptualHash), SimilarityHasher.hammingDistance(h1, h2) <= maxHashDistance {
                            cluster.append(other)
                            used.insert(other.id)
                        }
                    }
                    if cluster.count > 1 {
                        clusters.append(cluster)
                    }
                }
                return clusters
            }

            for photo in photos {
                guard let photoDate = photo.date else { continue }

                if let last = lastDate {
                    let gap = photoDate.timeIntervalSince(last)
                    if gap <= maxTimeGap {
                        // Same group
                        currentGroup.append(photo)
                    } else {
                        // New group - process previous
                        if currentGroup.count > 1 {
                            // Subgroup by hash similarity
                            let hashClusters = clusterByHash(currentGroup)
                            for cluster in hashClusters {
                                let sorted = cluster.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
                                let group = SimilarityGroup(photos: sorted)
                                bucket.append(group)
                                selected.formUnion(sorted.dropFirst().map { $0.id })
                            }
                        }
                        currentGroup = [photo]
                    }
                } else {
                    currentGroup = [photo]
                }
                lastDate = photoDate
            }

            // Don't forget last group
            if currentGroup.count > 1 {
                let hashClusters = clusterByHash(currentGroup)
                for cluster in hashClusters {
                    let sorted = cluster.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
                    let group = SimilarityGroup(photos: sorted)
                    bucket.append(group)
                    selected.formUnion(sorted.dropFirst().map { $0.id })
                }
            }

            groups = bucket.sorted { $0.latestDate > $1.latestDate }
        }

        isLoading = false
    }

    private func fetchMetadata(ids: [String]) -> [PhotoMetadata] {
        let ctx = PersistenceController.shared.container.viewContext
        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id IN %@", ids)
        return (try? ctx.fetch(req)) ?? []
    }
    
    // MARK: - Selection
    
    private func selectAllSimilar() {
        for group in groups {
            for photo in group.photos.dropFirst() {
                selected.insert(photo.id)
            }
        }
    }
    
    private func toggleSelectAllInGroup(_ group: SimilarityGroup) {
        HapticManager.lightTap()
        let duplicates = Array(group.photos.dropFirst())
        let allSelected = duplicates.allSatisfy { selected.contains($0.id) }
        
        if allSelected {
            for photo in duplicates {
                selected.remove(photo.id)
            }
        } else {
            for photo in duplicates {
                selected.insert(photo.id)
            }
        }
    }

    // MARK: - Delete

    private func deleteSelected() {
        guard !selected.isEmpty else { return }
        isDeleting = true
        
        let idsToDelete = Array(selected)
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: idsToDelete, options: nil)
        
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assets)
        }, completionHandler: { success, error in
            Task { @MainActor in
                if success {
                    // Remove from union-find
                    for id in idsToDelete {
                        await SimilarityUnionFind.shared.remove(id)
                    }
                    
                    // Remove from Core Data
                    let ctx = PersistenceController.shared.container.viewContext
                    let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
                    req.predicate = NSPredicate(format: "id IN %@", idsToDelete)
                    let items = (try? ctx.fetch(req)) ?? []
                    for item in items {
                        ctx.delete(item)
                    }
                    try? ctx.save()
                    
                    selected.removeAll()
                    await loadGroups()
                    
                    if groups.isEmpty {
                        dismiss()
                    }
                } else if let error {
                    print("Delete error:", error)
                }
                isDeleting = false
            }
        })
    }
}

// MARK: - Similar Group Section

private struct SimilarGroupSection: View {
    let group: SimilarityGroup
    let selectedIDs: Set<String>
    let onToggle: (PhotoMetadata) -> Void
    let onSelectAll: () -> Void
    
    private let columns = [
        GridItem(.adaptive(minimum: 120), spacing: 8)
    ]
    
    private var allSelected: Bool {
        group.photos.dropFirst().allSatisfy { selectedIDs.contains($0.id) }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(group.photos.count) Similar")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(group.latestDate.formatted(date: .abbreviated, time: .omitted))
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
                ForEach(Array(group.photos.enumerated()), id: \.element.id) { index, photo in
                    CleanupTileView(
                        photo: photo,
                        size: 120,
                        isSelected: selectedIDs.contains(photo.id),
                        showBestBadge: index == 0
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
