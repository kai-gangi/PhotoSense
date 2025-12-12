//
//  EmbeddingProgressManager.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//

import Foundation
import CoreData
import Photos

/// Tracks background embedding progress for face, scene, and OCR embeddings.
@MainActor
final class EmbeddingProgressManager: ObservableObject {
    
    static let shared = EmbeddingProgressManager()
    
    @Published private(set) var isProcessing = false
    @Published private(set) var totalCount = 0
    @Published private(set) var processedCount = 0
    // Persisted state keys
    private let processedCountKey = "EmbeddingProgressManager.processedCount"
    private let totalCountKey = "EmbeddingProgressManager.totalCount"
    private let lastProcessedDateKey = "EmbeddingProgressManager.lastProcessedDate"
    
    /// Returns progress as a value between 0 and 1.
    var progress: Double {
        guard totalCount > 0 else { return 1.0 }
        return Double(processedCount) / Double(totalCount)
    }
    /// Returns progress as a percentage.
    var progressPercent: Int {
        Int(progress * 100)
    }
    /// True if all embedding jobs are complete.
    var isComplete: Bool {
        !isProcessing && (totalCount == 0 || processedCount >= totalCount)
    }
    /// Status message for UI display.
    var statusMessage: String {
        if isComplete {
            return "All photos indexed"
        } else {
            return "Indexing photos: \(processedCount)/\(totalCount)"
        }
    }
    
    private var progressTimer: Timer?
    
    private init() {
        // Restore persisted progress
        loadPersistedProgress()
    }
    
    // MARK: - Persistence
    
    /// Loads persisted progress from UserDefaults.
    private func loadPersistedProgress() {
        let defaults = UserDefaults.standard
        let lastDate = defaults.object(forKey: lastProcessedDateKey) as? Date
        
        // Only restore if last processing was within last 24 hours
        if let lastDate = lastDate, Date().timeIntervalSince(lastDate) < 86400 {
            processedCount = defaults.integer(forKey: processedCountKey)
            totalCount = defaults.integer(forKey: totalCountKey)
        }
    }
    
    private func persistProgress() {
        let defaults = UserDefaults.standard
        defaults.set(processedCount, forKey: processedCountKey)
        defaults.set(totalCount, forKey: totalCountKey)
        defaults.set(Date(), forKey: lastProcessedDateKey)
    }
    
    // MARK: - Start Background Processing
    
    func startIfNeeded() async {
        guard !isProcessing else { return }
        
        let ids = await fetchPhotosNeedingProcessing()
        
        guard !ids.isEmpty else {
            // All done - update state
            if totalCount > 0 {
                processedCount = totalCount
            }
            isProcessing = false
            return
        }
        
        // If we have new photos to process, update totals
        let previouslyProcessed = await countAlreadyProcessedPhotos()
        totalCount = ids.count + previouslyProcessed
        processedCount = previouslyProcessed
        isProcessing = true
        
        persistProgress()
        
        // Enqueue all work items to WorkScheduler
        await WorkScheduler.shared.resetProgress()
        await WorkScheduler.shared.enqueueMany(ids.map { .fullAnalysis(assetID: $0) })
        
        // Start polling for progress
        startProgressPolling()
    }
    
    // MARK: - Progress Polling
    
    private func startProgressPolling() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.updateProgress()
            }
        }
    }
    
    private func updateProgress() async {
        let schedulerProcessed = await WorkScheduler.shared.processedCount
        let schedulerTotal = await WorkScheduler.shared.totalEnqueued
        
        // Calculate actual progress: previously processed + currently processed by scheduler
        let alreadyDone = totalCount - schedulerTotal
        processedCount = min(alreadyDone + schedulerProcessed, totalCount)
        
        persistProgress()
        
        let schedulerProgress = await WorkScheduler.shared.progress
        
        if schedulerProgress >= 1.0 {
            processedCount = totalCount // Ensure we show 100%
            isProcessing = false
            progressTimer?.invalidate()
            progressTimer = nil
            
            // Notify UI that indexing is complete
            WorkNotificationCenter.shared.notify()
        }
    }
    
    // MARK: - Fetch Photos Needing Processing
    
    private func fetchPhotosNeedingProcessing() async -> [String] {
        let ctx = PersistenceController.shared.newBackgroundContext()
        
        return await ctx.perform {
            // Photos that haven't been checked for faces yet
            let req = NSFetchRequest<NSDictionary>(entityName: "PhotoMetadata")
            req.predicate = NSPredicate(format: "faceChecked == NO")
            req.resultType = .dictionaryResultType
            req.propertiesToFetch = ["id"]
            
            let rows = (try? ctx.fetch(req)) ?? []
            return rows.compactMap { $0["id"] as? String }
        }
    }
    
    private func countAlreadyProcessedPhotos() async -> Int {
        let ctx = PersistenceController.shared.newBackgroundContext()
        
        return await ctx.perform {
            let req = NSFetchRequest<PhotoMetadata>(entityName: "PhotoMetadata")
            req.predicate = NSPredicate(format: "faceChecked == YES")
            return (try? ctx.count(for: req)) ?? 0
        }
    }
}
