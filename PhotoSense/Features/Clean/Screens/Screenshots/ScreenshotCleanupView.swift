import SwiftUI
import CoreData

struct ScreenshotCleanupView: View {

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(key: "date", ascending: false)],
        predicate: NSPredicate(format: "fileType == %@", "screenshot")
    ) private var screenshots: FetchedResults<PhotoMetadata>

    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CleanupGridView(
            title: "Screenshots",
            photos: Array(screenshots)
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
