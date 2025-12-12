import Foundation
import CoreData
import Photos
import SwiftUI

@MainActor
final class DuplicateCleanupViewModel: ObservableObject {

    struct Group: Identifiable {
        let id: String          // exactFileHash
        let photos: [PhotoMetadata]
    }

    @Published var groups: [Group] = []
    @Published var selectedIDs: Set<String> = []   // ids to delete
    @Published var isLoading = false
    @Published var isDeleting = false

    private let container = PersistenceController.shared.container

    init() {
        Task { await load() }
    }

    func load() async {
        isLoading = true
        let context = container.viewContext  // Use main context for UI

        let groups = await MainActor.run { () -> [Group] in
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "duplicateHash != nil")
            req.fetchBatchSize = 200

            let photos = (try? context.fetch(req)) ?? []
            let grouped = Dictionary(grouping: photos) { $0.duplicateHash ?? "" }

            return grouped
                .filter { $0.value.count > 1 }
                .map { (hash, photos) in
                    // Sort by date, newest first
                    let sorted = photos.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
                    return Group(id: hash, photos: sorted)
                }
                .sorted { $0.photos.count > $1.photos.count }
        }

        self.groups = groups

        // auto-select "all but one" in each group
        var preselected = Set<String>()
        for group in groups {
            // keep first, select the rest
            for photo in group.photos.dropFirst() {
                preselected.insert(photo.id)
            }
        }
        self.selectedIDs = preselected
        isLoading = false
    }

    var totalSelectedCount: Int {
        selectedIDs.count
    }
    
    var selectedStorageSize: String {
        "\(selectedIDs.count) photos"
    }

    func toggleSelection(photo: PhotoMetadata) {
        if selectedIDs.contains(photo.id) {
            selectedIDs.remove(photo.id)
        } else {
            selectedIDs.insert(photo.id)
        }
    }
    
    func selectAllDuplicates() {
        var newSelection = Set<String>()
        for group in groups {
            // Select all except first (best) in each group
            for photo in group.photos.dropFirst() {
                newSelection.insert(photo.id)
            }
        }
        selectedIDs = newSelection
    }
    
    func deselectAll() {
        selectedIDs.removeAll()
    }
    
    func selectAllInGroup(_ group: Group) {
        // Toggle: if all are selected, deselect all; otherwise select all except first
        let duplicates = Array(group.photos.dropFirst())
        let allSelected = duplicates.allSatisfy { selectedIDs.contains($0.id) }
        
        if allSelected {
            for photo in duplicates {
                selectedIDs.remove(photo.id)
            }
        } else {
            for photo in duplicates {
                selectedIDs.insert(photo.id)
            }
        }
    }

    func deleteSelected(completion: @escaping () -> Void) {
        guard !selectedIDs.isEmpty else { return }

        isDeleting = true

        let idsToDelete = Array(selectedIDs)

        // 1. Delete from Photos library
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: idsToDelete, options: nil)

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assets)
        }, completionHandler: { success, error in
            Task { @MainActor in
                if success {
                    // 2. Clean up Core Data
                    await self.removeFromCoreData(ids: idsToDelete)
                    await self.load()
                } else if let error {
                    print("Delete error:", error)
                }
                self.isDeleting = false
                completion()
            }
        })
    }

    private func removeFromCoreData(ids: [String]) async {
        let context = container.newBackgroundContext()
        context.undoManager = nil

        await context.perform {
            let req: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
            req.predicate = NSPredicate(format: "id IN %@", ids)
            let photos = (try? context.fetch(req)) ?? []

            for p in photos {
                context.delete(p)
            }

            try? context.save()
        }
    }
}
