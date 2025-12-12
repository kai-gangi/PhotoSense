
import SwiftUI

/// Main tab view for app navigation.
struct MainTabView: View {
    @State private var selectedTab = 1
    @StateObject private var swipeVM = SwipeViewModel()

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                CleanScreen()
            }
            .tabItem {
                Label("Clean", systemImage: "sparkles")
            }
            .tag(0)

            SwipeScreen(viewModel: swipeVM)
                .tabItem {
                    Label("Swipe", systemImage: "rectangle.stack")
                }
                .tag(1)

            ChatScreen()
                .tabItem {
                    Label("Chat", systemImage: "bubble.left.and.bubble.right")
                }
                .tag(2)
        }
        .tint(.cyan)
        .onChange(of: selectedTab) { _, _ in
            HapticManager.lightTap()
        }
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor.black.withAlphaComponent(0.95)
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}
