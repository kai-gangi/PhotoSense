import SwiftUI
import Photos

struct SimilarityGroupSection: View {
    let group: SimilarityGroup
    @Binding var selected: Set<String>

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(group.photos, id: \.id) { photo in
                    let isBest = photo.id == group.photos.first!.id
                    let isSelected = selected.contains(photo.id)

                    CleanupTileView(
                        photo: photo,
                        size: tileSize,
                        isSelected: !isBest && isSelected
                    ) {
                        if !isBest {
                            toggle(photo.id)
                        }
                    }
                    .overlay(
                        isBest ? bestBadge : nil,
                        alignment: .topLeading
                    )
                }
            }
            .padding(16)
            .background(Color.white.opacity(0.05))
            .cornerRadius(16)
        }
    }

    private var tileSize: CGFloat {
        (UIScreen.main.bounds.width - 32 - 12 - 32) / 2
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text(group.title)
                .font(.headline)
                .foregroundColor(.white)

            Spacer()

            Button(selectAllTitle) {
                toggleGroup()
            }
            .foregroundColor(.white.opacity(0.8))
        }
    }

    private var selectAllTitle: String {
        let allIds = Set(group.photos.dropFirst().map { $0.id })
        return allIds.isSubset(of: selected) ? "Deselect All" : "Select All"
    }

    // MARK: Toggles

    private func toggle(_ id: String) {
        if selected.contains(id) {
            selected.remove(id)
        } else {
            selected.insert(id)
        }
    }

    private func toggleGroup() {
        let others = group.photos.dropFirst().map { $0.id }
        let allSelected = others.allSatisfy { selected.contains($0) }

        if allSelected {
            selected.subtract(others)
        } else {
            selected.formUnion(others)
        }
    }

    // MARK: Badge

    private var bestBadge: some View {
        Text("Best")
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.purple)
            .cornerRadius(8)
            .foregroundColor(.white)
            .padding(6)
    }
}
