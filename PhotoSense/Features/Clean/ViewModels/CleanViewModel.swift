import Foundation
import Combine
import SwiftUI
import CoreData

@MainActor
final class CleanViewModel: ObservableObject {

    // MARK: - Published UI State
    @Published private(set) var stats: CleanStats = .empty
    @Published private(set) var isInitialLoading = true

    // MARK: - Private
    private var cancellables: Set<AnyCancellable> = []
    private let statsService: CleanStatsServiceProtocol = CleanStatsService.shared

    /// The last stable snapshot used for UI display
    private var frozenSnapshot: CleanStats = .empty
    private var hasFrozen = false

    // MARK: - Init

    init() {
        observePipelineTicks()
    }

    // MARK: - Load

    func loadIfNeeded() {
        guard isInitialLoading else { return }

        Task {
            await refreshStats(forceSnapshot: true)
            isInitialLoading = false
        }
    }

    // MARK: - Stats Accessors

    func count(for cat: CleanCategory) -> Int {
        frozenSnapshot.counts[cat] ?? 0
    }

    func storageSize(for cat: CleanCategory) -> String {
        let raw = frozenSnapshot.sizeBytes[cat] ?? 0
        return ByteCountFormatter.string(fromByteCount: raw, countStyle: .file)
    }

    func isLoadingFor(_ cat: CleanCategory) -> Bool {
        frozenSnapshot.loading[cat] ?? false
    }

    var totalCleanablePhotos: Int {
        CleanCategory.allCases.reduce(0) { $0 + count(for: $1) }
    }

    var totalCleanableStorage: String {
        let total = CleanCategory.allCases.reduce(Int64(0)) {
            $0 + (frozenSnapshot.sizeBytes[$1] ?? 0)
        }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }

    // MARK: - Snapshot Logic

    private func freezeSnapshotIfNeeded() {
        if !hasFrozen {
            frozenSnapshot = stats
            hasFrozen = true
        }
    }

    private func thawSnapshot() {
        frozenSnapshot = stats
    }

    // MARK: - Live Updates

    func refreshStats(forceSnapshot: Bool = false) async {
        let newStats = await statsService.fetchStats()
        stats = newStats

        // Use a stable snapshot unless explicitly told to reset
        if forceSnapshot {
            thawSnapshot()
        } else {
            freezeSnapshotIfNeeded()
        }
    }

    // MARK: - Pipeline Tick Listener

    private func observePipelineTicks() {
        WorkNotificationCenter.shared.$tick
            .debounce(for: .milliseconds(150), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                Task { await self.refreshStats() }
            }
            .store(in: &cancellables)
    }
}
