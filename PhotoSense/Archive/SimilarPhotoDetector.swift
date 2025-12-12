////
////  SimilarPhotoDetector.swift
////  PhotoSense
////
////  Purpose:
////  Detect visually similar photos using perceptual hashing and Vision framework.
////
////  Responsibilities:
////  - Compute perceptual hashes (pHash) for images
////  - Calculate Hamming distance between hashes
////  - Use Vision framework for feature extraction (alternative/complementary)
////  - Group similar photos based on similarity threshold
////
////  Algorithm:
////  1. Perceptual Hashing: Resize image → Grayscale → DCT → Hash
////  2. Hamming Distance: Compare bit differences between hashes
////  3. Grouping: Cluster photos with distance below threshold
////
//
//import Photos
//import UIKit
//import Vision
//import Accelerate
//import CoreData
//
//@MainActor
//class SimilarPhotoDetector {
//    
//    // MARK: - Configuration
//    
//    private let similarityThreshold: Float
//    private let timeWindowSeconds: TimeInterval
//    
//    init(similarityThreshold: Float = 0.88, timeWindowMinutes: Double = 60) {
//        self.similarityThreshold = similarityThreshold
//        self.timeWindowSeconds = timeWindowMinutes * 60
//    }
//    
//    // MARK: - Public API with Temporal Clustering
//    
//    /// Find groups of similar photos using temporal clustering + Vision framework
//    func findSimilarGroups(photoIds: [String]) async -> [[String]] {
//        print("🔍 Analyzing \(photoIds.count) photos with temporal + Vision clustering...")
//        print("  Time window: \(timeWindowSeconds / 60) minutes")
//        print("  Similarity threshold: \(similarityThreshold)")
//        
//        // Step 1: Get creation dates and cluster by time
//        let photoTimes = await getPhotoTimes(photoIds: photoIds)
//        let temporalClusters = clusterByTime(photoTimes: photoTimes)
//        
//        print("  📅 Created \(temporalClusters.count) temporal clusters")
//        
//        // Step 2: Within each temporal cluster, find visually similar photos
//        var allSimilarGroups: [[String]] = []
//        
//        for (index, cluster) in temporalClusters.enumerated() {
//            guard cluster.count > 1 else { continue } // Need at least 2 photos to compare
//            
//            print("  🔍 Analyzing temporal cluster \(index + 1)/\(temporalClusters.count) (\(cluster.count) photos)")
//            
//            let similarGroups = await findSimilarInCluster(photoIds: cluster)
//            allSimilarGroups.append(contentsOf: similarGroups)
//        }
//        
//        print("✅ Found \(allSimilarGroups.count) similar groups total")
//        
//        // Debug output
//        for (index, group) in allSimilarGroups.prefix(5).enumerated() {
//            print("  Group \(index + 1): \(group.count) photos")
//        }
//        
//        return allSimilarGroups
//    }
//    
//    // MARK: - Temporal Clustering
//    
//    private func getPhotoTimes(photoIds: [String]) async -> [(id: String, date: Date)] {
//        await withCheckedContinuation { continuation in
//            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: photoIds, options: nil)
//            var results: [(id: String, date: Date)] = []
//            
//            fetchResult.enumerateObjects { asset, _, _ in
//                if let date = asset.creationDate {
//                    results.append((id: asset.localIdentifier, date: date))
//                }
//            }
//            
//            continuation.resume(returning: results)
//        }
//    }
//    
//    private func clusterByTime(photoTimes: [(id: String, date: Date)]) -> [[String]] {
//        // Sort by date
//        let sorted = photoTimes.sorted { $0.date < $1.date }
//        
//        var clusters: [[String]] = []
//        var currentCluster: [String] = []
//        var currentClusterStart: Date?
//        
//        for photo in sorted {
//            if let clusterStart = currentClusterStart {
//                // Check if photo is within time window of cluster start
//                let timeDiff = photo.date.timeIntervalSince(clusterStart)
//                
//                if timeDiff <= timeWindowSeconds {
//                    // Add to current cluster
//                    currentCluster.append(photo.id)
//                } else {
//                    // Start new cluster
//                    if currentCluster.count > 1 {
//                        clusters.append(currentCluster)
//                    }
//                    currentCluster = [photo.id]
//                    currentClusterStart = photo.date
//                }
//            } else {
//                // First photo in first cluster
//                currentCluster = [photo.id]
//                currentClusterStart = photo.date
//            }
//        }
//        
//        // Add final cluster
//        if currentCluster.count > 1 {
//            clusters.append(currentCluster)
//        }
//        
//        return clusters
//    }
//    
//    // MARK: - Vision Similarity (within temporal cluster)
//    
//    private func findSimilarInCluster(photoIds: [String]) async -> [[String]] {
//        // Extract features for all photos in this cluster
//        var photoFeatures: [(id: String, features: [Float])] = []
//        
//        for id in photoIds {
//            if let features = await extractFeatures(for: id) {
//                photoFeatures.append((id: id, features: features))
//            }
//        }
//        
//        // Compare features using cosine similarity
//        var similarGroups: [[String]] = []
//        var processed: Set<String> = []
//        
//        for i in 0..<photoFeatures.count {
//            let photo1 = photoFeatures[i]
//            guard !processed.contains(photo1.id) else { continue }
//            
//            var group: [String] = [photo1.id]
//            processed.insert(photo1.id)
//            
//            for j in (i+1)..<photoFeatures.count {
//                let photo2 = photoFeatures[j]
//                guard !processed.contains(photo2.id) else { continue }
//                
//                let similarity = cosineSimilarity(photo1.features, photo2.features)
//                
//                if similarity >= similarityThreshold {
//                    group.append(photo2.id)
//                    processed.insert(photo2.id)
//                }
//            }
//            
//            if group.count >= 2 {
//                similarGroups.append(group)
//            }
//        }
//        
//        return similarGroups
//    }
//    
//    // MARK: - Vision Feature Extraction (Core Data only)
//    
//    private func extractFeatures(for photoId: String) async -> [Float]? {
//        // Get asset metadata first
//        guard let asset = await getAsset(for: photoId),
//              let modificationDate = asset.modificationDate else {
//            return nil
//        }
//        
//        // ✅ Check Core Data cache first
//        let request: NSFetchRequest<PhotoMetadata> = PhotoMetadata.fetchRequest()
//        request.predicate = NSPredicate(format: "id == %@", photoId)
//        
//        let results = PersistenceController.shared.fetch(request)
//        if let metadata = results.first,
//           let data = metadata.visionFeatures,
//           metadata.featuresUpdatedDate == modificationDate {
//            // Cache hit
//            if let features = metadata.decodeVisionFeatures() {
//                print("✅ Vision features cache hit for \(photoId)")
//                return features
//            }
//        }
//        
//        // Cache miss - extract features
//        guard let image = await loadImage(for: photoId),
//              let cgImage = image.cgImage else {
//            print("  ⚠️ Failed to load image for \(photoId)")
//            return nil
//        }
//        
//        let features = await withCheckedContinuation { continuation in
//            let request = VNGenerateImageFeaturePrintRequest()
//            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
//            
//            do {
//                try handler.perform([request])
//                
//                if let observation = request.results?.first as? VNFeaturePrintObservation {
//                    let featureData = observation.data
//                    if featureData.count % MemoryLayout<Float>.size == 0 && featureData.count > 0 {
//                        let features = featureData.withUnsafeBytes { buffer in
//                            Array(buffer.bindMemory(to: Float.self))
//                        }
//                        continuation.resume(returning: features)
//                    } else {
//                        continuation.resume(returning: [])
//                    }
//                } else {
//                    continuation.resume(returning: [])
//                }
//            } catch {
//                print("  ❌ Vision error: \(error.localizedDescription)")
//                continuation.resume(returning: [])
//            }
//        }
//        
//        // ✅ Save to Core Data
//        if !features.isEmpty {
//            if let metadata = results.first {
//                metadata.visionFeatures = PhotoMetadata.encodeVisionFeatures(features)
//                metadata.featuresUpdatedDate = modificationDate
//                _ = PersistenceController.shared.save()
//            }
//        }
//        
//        return features
//    }
//    
//    private func getAsset(for photoId: String) async -> PHAsset? {
//        await withCheckedContinuation { continuation in
//            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [photoId], options: nil)
//            continuation.resume(returning: fetchResult.firstObject)
//        }
//    }
//    
//    // MARK: - Similarity Calculation
//    
//    private func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
//        guard a.count == b.count else { return 0 }
//        
//        var dotProduct: Float = 0
//        var magnitudeA: Float = 0
//        var magnitudeB: Float = 0
//        
//        for i in 0..<a.count {
//            dotProduct += a[i] * b[i]
//            magnitudeA += a[i] * a[i]
//            magnitudeB += b[i] * b[i]
//        }
//        
//        let magnitude = sqrt(magnitudeA) * sqrt(magnitudeB)
//        return magnitude > 0 ? dotProduct / magnitude : 0
//    }
//    
//    // MARK: - Image Loading
//    
//    private func loadImage(for photoId: String) async -> UIImage? {
//        await withCheckedContinuation { continuation in
//            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [photoId], options: nil)
//            guard let asset = fetchResult.firstObject else {
//                continuation.resume(returning: nil)
//                return
//            }
//            
//            let options = PHImageRequestOptions()
//            options.isSynchronous = false
//            options.deliveryMode = .highQualityFormat
//            options.resizeMode = .fast
//            options.isNetworkAccessAllowed = true // ✅ Enable iCloud download
//            
//            // Add progress handler for debugging
//            options.progressHandler = { progress, error, stop, info in
//                if let error = error {
//                    print("    📥 Download progress for \(photoId): \(Int(progress * 100))% - Error: \(error.localizedDescription)")
//                }
//            }
//            
//            PHImageManager.default().requestImage(
//                for: asset,
//                targetSize: CGSize(width: 512, height: 512),
//                contentMode: .aspectFit,
//                options: options
//            ) { image, info in
//                if let error = info?[PHImageErrorKey] as? Error {
//                    print("    ❌ Image load error for \(photoId): \(error.localizedDescription)")
//                }
//                
//                // Check if this is the final high-quality result
//                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
//                
//                // Only return if we have an image OR it's the final callback
//                if image != nil || !isDegraded {
//                    continuation.resume(returning: image)
//                }
//            }
//        }
//    }
//}
//
