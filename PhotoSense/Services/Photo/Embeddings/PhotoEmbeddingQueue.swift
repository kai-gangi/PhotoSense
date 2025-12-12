//
//  PhotoEmbeddingQueue.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/11/25.
//

import Foundation

actor PhotoEmbeddingQueue {
    private var queue: [String] = []

    func enqueue(_ id: String) {
        queue.append(id)
    }

    func enqueueMany(_ ids: [String]) {
        queue.append(contentsOf: ids)
    }

    func dequeue() -> String? {
        guard !queue.isEmpty else { return nil }
        return queue.removeFirst()
    }

    var isEmpty: Bool {
        queue.isEmpty
    }
}

