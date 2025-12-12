import Foundation

actor SimilarityUnionFind {

    static let shared = SimilarityUnionFind()

    private var parent: [String: String] = [:]
    private var rank: [String: Int] = [:]

    // MARK: - Core DSU

    private func makeSet(_ id: String) {
        guard parent[id] == nil else { return }
        parent[id] = id
        rank[id] = 0
    }

    private func findInternal(_ id: String) -> String? {
        guard var root = parent[id] else { return nil }

        // Find root
        while let p = parent[root], p != root {
            root = p
        }

        // Path compression
        var node = id
        while let p = parent[node], p != root {
            parent[node] = root
            node = p
        }

        return root
    }

    func find(_ id: String) -> String? {
        findInternal(id)
    }

    func union(_ a: String, _ b: String) {
        makeSet(a)
        makeSet(b)

        guard let rootA = findInternal(a), let rootB = findInternal(b), rootA != rootB else {
            return
        }

        let rankA = rank[rootA] ?? 0
        let rankB = rank[rootB] ?? 0

        if rankA < rankB {
            parent[rootA] = rootB
        } else if rankA > rankB {
            parent[rootB] = rootA
        } else {
            parent[rootB] = rootA
            rank[rootA] = rankA + 1
        }
    }

    func remove(_ id: String) {
        parent.removeValue(forKey: id)
        rank.removeValue(forKey: id)
        // Lazy cleanup: we don't re-normalize clusters; next `clusters()` call will naturally ignore missing ids.
    }

    func reset() {
        parent.removeAll()
        rank.removeAll()
    }

    // MARK: - Clusters

    /// All clusters of size ≥ minSize.
    func clusters(minSize: Int = 2) -> [[String]] {
        var groups: [String: [String]] = [:]

        for id in parent.keys {
            guard let root = findInternal(id) else { continue }
            groups[root, default: []].append(id)
        }

        return groups.values.filter { $0.count >= minSize }
    }

    /// Cluster containing a specific id.
    func clusterContaining(_ id: String, minSize: Int = 2) -> [String] {
        guard let root = findInternal(id) else { return [] }

        var members: [String] = []
        for key in parent.keys {
            if let r = findInternal(key), r == root {
                members.append(key)
            }
        }

        return members.count >= minSize ? members : []
    }
}
