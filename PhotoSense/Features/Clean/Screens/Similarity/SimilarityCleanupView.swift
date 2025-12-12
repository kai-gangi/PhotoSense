import SwiftUI
import CoreData
import Photos

@MainActor
struct SimilarityCleanupView: View {

    @State private var groups: [SimilarityGroup] = []
    @State private var selected: Set<String> = []

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 24) {
                    ForEach(groups) { group in
                        SimilarityGroupSection(
                            group: group,
                            selected: $selected
                        )
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }

            if !selected.isEmpty {
                bottomBar
            }
        }
        .task { await loadGroups() }
    }

    // MARK: - Load Groups from DuplicateUnionFind

    private func loadGroups() async {
        let clusters = await SimilarityUnionFind.shared.clusters()

        // Convert to richer model
        var bucket: [SimilarityGroup] = []

        for cluster in clusters where cluster.count > 1 {
            let photos = fetchMetadata(ids: cluster)
            guard photos.count > 1 else { continue }

            // Sort newest → oldest
            let sorted = photos.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }

            let group = SimilarityGroup(photos: sorted)
            bucket.append(group)

            // Auto-select all *except* best
            selected.formUnion(sorted.dropFirst().map { $0.id })
        }

        groups = bucket.sorted { $0.latestDate > $1.latestDate }
    }

    private func fetchMetadata(ids: [String]) -> [PhotoMetadata] {
        let ctx = PersistenceController.shared.container.viewContext

        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id IN %@", ids)
        return (try? ctx.fetch(req)) ?? []
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        VStack(spacing: 10) {
            Text("\(selected.count) Items Selected")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))

            Button(role: .destructive) {
                deleteSelected()
            } label: {
                HStack {
                    Image(systemName: "trash")
                    Text("Delete Selected")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .cornerRadius(14)
                .foregroundColor(.white)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(22)
        .padding(.horizontal)
        .transition(.move(edge: .bottom))
    }

    // MARK: - Delete

    private func deleteSelected() {
        let ctx = PersistenceController.shared.container.viewContext

        let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
        req.predicate = NSPredicate(format: "id IN %@", Array(selected))

        let items = (try? ctx.fetch(req)) ?? []
        for item in items {
            ctx.delete(item)
        }
        try? ctx.save()

        selected.removeAll()
        Task { await loadGroups() }
    }
}
