import Foundation

struct SimilarityGroup: Identifiable {
    let id = UUID()
    let photos: [PhotoMetadata]

    var latestDate: Date {
        photos.first?.date ?? .distantPast
    }

    var title: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd"
        return formatter.string(from: latestDate)
    }
}
