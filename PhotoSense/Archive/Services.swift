import Foundation
import UIKit
final class Services: ObservableObject {
    
    static let shared = Services()
    private init() {
        print("🔵 Services.init() - NO-OP MODE")
    }

    // Stub everything with empty implementations
    lazy var photoSearchService = StubPhotoSearchService()
    lazy var faceSearchService = StubFaceSearchService()
    lazy var semanticSearchService = StubSemanticSearchService()
    lazy var embeddingWarmup = StubEmbeddingWarmup()
    lazy var importer = StubPhotoImporter()
}

// MARK: - Stub Implementations

class StubPhotoSearchService {
    func photoExists(_ id: String) -> Bool { false }
    func deletePhotos(_ ids: [String]) async throws {}
    func createAlbum(name: String, photoIds: [String]) async throws -> Int { 0 }
}

class StubFaceSearchService {
    func findSimilarFaces(uploadedImage: UIImage) async -> [PhotoMetadata] { [] }
    func findMatchingFaces(for id: String) async -> [PhotoMetadata] { [] }
}

class StubSemanticSearchService {
    // Add any methods you use
}

class StubEmbeddingWarmup {
    // Add any methods you use
}

class StubPhotoImporter {
    func importAllPhotos() async {}
}
