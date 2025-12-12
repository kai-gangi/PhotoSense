import Foundation

/// In-memory index for perceptual hashes and duplicate detection.
actor SimilarityIndex {
    static let shared = SimilarityIndex()
    private var hashes: [String: UInt64] = [:]
    /// Sets the hash for a photo ID.
    func setHash(_ hash: UInt64, for id: String) {
        hashes[id] = hash
    }
    /// Returns the hash for a photo ID.
    func hash(for id: String) -> UInt64? {
        hashes[id]
    }
    /// Removes a photo ID from the index.
    func remove(id: String) {
        hashes.removeValue(forKey: id)
    }
    /// Clears the index.
    func reset() {
        hashes.removeAll()
    }
    /// Returns all near-duplicates of a hash, excluding the given ID.
    func nearDuplicates(ofHash hash: UInt64,
                        for id: String,
                        maxDistance: Int) -> [String] {
        hashes.compactMap { (otherId, otherHash) in
            guard otherId != id else { return nil }
            let d = SimilarityHasher.hammingDistance(hash, otherHash)
            return d <= maxDistance ? otherId : nil
        }
    }
    /// Returns a snapshot of the index for debugging.
    func snapshot() -> [String: UInt64] {
        hashes
    }
}
