import SwiftUI

@main
struct PhotoSenseApp: App {
    @StateObject private var warmup = WarmupCoordinator()
    private let persistence = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if warmup.isRunning {
                    ProgressView("Starting…")
                } else {
                    MainTabView()
                        .environment(\.managedObjectContext, persistence.container.viewContext)
                }
            }
            .transition(.opacity)
            .task { await warmup.start() }
        }
    }
}
