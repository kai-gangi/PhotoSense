//
//  PhotoEmbeddingQueue.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//

import Foundation

/// Queue for managing photo embedding jobs.
actor PhotoEmbeddingQueue {
    private var queue: [String] = []
    /// Adds a photo ID to the queue.
    func enqueue(_ id: String) {
        queue.append(id)
    }
    /// Adds multiple photo IDs to the queue.
    func enqueueMany(_ ids: [String]) {
        queue.append(contentsOf: ids)
    }
    /// Removes and returns the next photo ID from the queue.
    func dequeue() -> String? {
        guard !queue.isEmpty else { return nil }
        return queue.removeFirst()
    }
    /// Returns true if the queue is empty.
    var isEmpty: Bool {
        queue.isEmpty
    }
}

