import SwiftUI
import Photos

struct DuplicatesCleanupView: View {

    @StateObject private var viewModel = DuplicateCleanupViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isLoading {
                loadingView
            } else if viewModel.groups.isEmpty {
                emptyView
            } else {
                contentView
            }
        }
        .background(Color.black.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if !viewModel.groups.isEmpty {
                    Menu {
                        Button("Select All Duplicates") {
                            HapticManager.lightTap()
                            viewModel.selectAllDuplicates()
                        }
                        Button("Deselect All") {
                            HapticManager.lightTap()
                            viewModel.deselectAll()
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
            Text("Finding duplicates…")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            
            Text("No Duplicates Found")
                .font(.title2.bold())
                .foregroundColor(.white)
            
            Text("Your library is looking clean!")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Content View
    
    private var contentView: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 24) {
                    ForEach(viewModel.groups) { group in
                        DuplicateGroupSection(
                            group: group,
                            selectedIDs: viewModel.selectedIDs,
                            onToggle: { photo in
                                viewModel.toggleSelection(photo: photo)
                            },
                            onSelectAll: {
                                viewModel.selectAllInGroup(group)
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
                        viewModel.selectedStorageSize,
                        systemImage: "arrow.down.circle.fill"
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.cyan)
                    
                    Spacer()
                    
                    Text("\(viewModel.totalSelectedCount) selected")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
                
                // Delete button
                Button {
                    HapticManager.mediumTap()
                    viewModel.deleteSelected {
                        if viewModel.groups.isEmpty {
                            dismiss()
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if viewModel.isDeleting {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.9)
                        } else {
                            Image(systemName: "trash.fill")
                        }
                        Text(viewModel.isDeleting ? "Deleting…" : "Delete Selected")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(viewModel.totalSelectedCount == 0 ? Color.white.opacity(0.1) : Color.red)
                    )
                    .foregroundColor(viewModel.totalSelectedCount == 0 ? .white.opacity(0.3) : .white)
                }
                .disabled(viewModel.totalSelectedCount == 0 || viewModel.isDeleting)
            }
            .padding()
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
            )
        }
    }
}

// MARK: - Duplicate Group Section

private struct DuplicateGroupSection: View {
    let group: DuplicateCleanupViewModel.Group
    let selectedIDs: Set<String>
    let onToggle: (PhotoMetadata) -> Void
    let onSelectAll: () -> Void
    
    private let columns = [
        GridItem(.adaptive(minimum: 120), spacing: 8)
    ]
    
    private var allSelected: Bool {
        // Check if all except first are selected
        group.photos.dropFirst().allSatisfy { selectedIDs.contains($0.id) }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(group.photos.count) Copies")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    if let date = group.photos.first?.date {
                        Text(date.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
                
                Spacer()
                
                Button {
                    HapticManager.lightTap()
                    onSelectAll()
                } label: {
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
