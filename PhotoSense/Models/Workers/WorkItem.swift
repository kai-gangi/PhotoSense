enum WorkItem: Sendable {
    case blur(assetID: String)
    case sceneEmbedding(assetID: String)
    case faceEmbedding(assetID: String)
    case perceptualHash(assetID: String)
    case duplicateHash(assetID: String)
    case ocr(assetID: String)
    
    /// Full analysis: blur + embeddings + OCR + hashing
    case fullAnalysis(assetID: String)
}
