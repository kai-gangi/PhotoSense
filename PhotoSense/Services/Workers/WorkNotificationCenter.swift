import Foundation
import Combine

final class WorkNotificationCenter: ObservableObject {
    static let shared = WorkNotificationCenter()

    // Every time this changes, SwiftUI's .onReceive can react to it
    @Published var tick: UUID = UUID()

    private init() {}

    /// Call this from background work (blur analysis, embeddings, etc.)
    /// whenever stats might have changed and the UI should refresh.
    func notify() {
        tick = UUID()
    }
}
