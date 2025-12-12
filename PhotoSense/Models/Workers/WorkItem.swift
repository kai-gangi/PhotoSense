enum WorkItem: Sendable {
    case blur(assetID: String)
    case sceneEmbedding(assetID: String)
    case faceEmbedding(assetID: String)
    case perceptualHash(assetID: String)
}
