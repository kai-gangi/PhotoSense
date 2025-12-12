//
//  WarmupProgressManager.swift
//  PhotoSense
//
//  Created by Kai Gangi on 12/10/25.
//
import Foundation

final class WarmupProgressManager {
    @MainActor
    private(set) var phase: String = "Starting…"

    @MainActor
    private(set) var value: Double = 0

    @MainActor
    func update(phase: String, progress: Double) {
        self.phase = phase
        self.value = progress
    }
}

