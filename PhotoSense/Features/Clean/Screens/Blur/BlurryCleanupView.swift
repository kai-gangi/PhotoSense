import SwiftUI
import CoreData

struct BlurryCleanupView: View {

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(key: "date", ascending: false)],
        predicate: NSPredicate(format: "isBlurry == YES")
    ) private var blurryPhotos: FetchedResults<PhotoMetadata>

    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CleanupGridView(
            title: "Blurry Photos",
            photos: Array(blurryPhotos)
        ) { selected in
            delete(selected)
            dismiss()
        }
    }

    private func delete(_ items: [PhotoMetadata]) {
        for item in items { ctx.delete(item) }
        try? ctx.save()
    }
}
