import Foundation

actor SimilarityIndex {

    static let shared = SimilarityIndex()

    /// photoID -> hash
    private var hashes: [String: UInt64] = [:]

    func setHash(_ hash: UInt64, for id: String) {
        hashes[id] = hash
    }

    func hash(for id: String) -> UInt64? {
        hashes[id]
    }

    func remove(id: String) {
        hashes.removeValue(forKey: id)
    }

    func reset() {
        hashes.removeAll()
    }

    /// All near-duplicates of this hash, excluding `id`.
    func nearDuplicates(ofHash hash: UInt64,
                        for id: String,
                        maxDistance: Int) -> [String] {
        hashes.compactMap { (otherId, otherHash) in
            guard otherId != id else { return nil }
            let d = SimilarityHasher.hammingDistance(hash, otherHash)
            return d <= maxDistance ? otherId : nil
        }
    }

    /// Raw snapshot if you ever need it for debugging.
    func snapshot() -> [String: UInt64] {
        hashes
    }
}
