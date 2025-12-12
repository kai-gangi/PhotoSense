
import SwiftUI

/// Main entry point for the PhotoSense app.
@main
struct PhotoSenseApp: App {
    @StateObject private var warmup = WarmupCoordinator()
    @State private var showSplash = true
    @State private var showOnboarding = false
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    private let persistence = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ZStack {
                // Main app content
                if !showSplash && !showOnboarding {
                    MainTabView()
                        .environment(\.managedObjectContext, persistence.container.viewContext)
                        .transition(.opacity.combined(with: .scale(scale: 1.02)))
                }

                // Onboarding screen for first-time users
                if showOnboarding {
                    OnboardingScreen {
                        hasCompletedOnboarding = true
                        withAnimation(.easeInOut(duration: 0.5)) {
                            showOnboarding = false
                        }
                    }
                    .transition(.opacity)
                }

                // Splash screen
                if showSplash {
                    SplashScreen()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.5), value: showSplash)
            .animation(.easeInOut(duration: 0.5), value: showOnboarding)
            .task {
                await warmup.start()
                // Show splash for at least 2.5 seconds
                try? await Task.sleep(nanoseconds: 2_500_000_000)

                if !hasCompletedOnboarding {
                    showSplash = false
                    showOnboarding = true
                } else {
                    showSplash = false
                }
            }
        }
    }
}
